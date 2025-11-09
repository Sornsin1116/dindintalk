  import 'dart:convert';
  import 'package:dindintalk/api_config.dart';
  import 'package:dindintalk/feed/home/home.dart';
  import 'package:dindintalk/feed/report.dart';
  import 'package:dindintalk/navbar.dart';
  import 'package:flutter/material.dart';
  import 'package:http/http.dart' as http;
  import 'package:intl/intl.dart';
  import 'package:shared_preferences/shared_preferences.dart';
  import 'editpost.dart';
  import 'dart:async';

  class ViewFullpost extends StatefulWidget {
    final int postId;
    final String pfImage;
    final String text;
    final String? image;
    final int catId;
    final String categoryName;
    final int likeCount;
    final int commentCount;
    final int postUserId;

    const ViewFullpost({
      super.key,
      required this.postId,
      required this.pfImage,
      required this.text,
      this.image,
      required this.catId,
      required this.categoryName,
      required this.likeCount,
      required this.commentCount,
      required this.postUserId,
    });

    @override
    State<ViewFullpost> createState() => _ViewFullpostState();
  }

  class _ViewFullpostState extends State<ViewFullpost> {
    bool isToggled = false;
    bool isBookmarked = false;
    final TextEditingController _commentController = TextEditingController();
    List<Map<String, dynamic>> comments = [];
    bool isLoading = true;
    String? token;
    int? currentUserId;
    Timer? _refreshTimer;

    Map<String, dynamic> users = {};

    // สำหรับ Like Logic
    bool isLiked = false;
    int likeCount = 0;

    // GlobalKey สำหรับจุดสามจุดและ profile
    final GlobalKey _moreKey = GlobalKey();
    final GlobalKey _profileKey = GlobalKey();

    @override
    void initState() {
      super.initState();
      likeCount = widget.likeCount;
      fetchPostDetail();
      initUser();
    }

    @override
    void dispose() {
      _refreshTimer?.cancel();
      super.dispose();
    }

    Future<void> initUser() async {
      final prefs = await SharedPreferences.getInstance();
      token = prefs.getString('token');
      currentUserId = await getUserIdFromToken();

      await fetchBookmarkStatus();

      // เริ่ม timer อัพเดต bookmark ทุก 5 วินาที
      _refreshTimer?.cancel();
      _refreshTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
        await fetchBookmarkStatus();
      });
    }

    Future<void> fetchBookmarkStatus() async {
      if (token == null || currentUserId == null) return;
      try {
        final url = Uri.parse('${ApiConfig.baseUrl}/user/bookmarks');
        final res = await http.get(
          url,
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        );

        if (res.statusCode == 200) {
          final dataRaw = jsonDecode(res.body);
          List<dynamic> bookmarksList = [];

          if (dataRaw is List) {
            bookmarksList = dataRaw;
          } else if (dataRaw is Map<String, dynamic> &&
              dataRaw.containsKey('bookmarks')) {
            bookmarksList = dataRaw['bookmarks'];
          }

          final bookmarked = bookmarksList.any(
            (item) =>
                item['postId'] == widget.postId &&
                item['userID'].toString() == currentUserId.toString(),
          );

          if (!mounted) return;
          setState(() {
            isBookmarked = bookmarked;
          });
          debugPrint(
            '📌 fetchBookmarkStatus: postId=${widget.postId}, bookmarked=$bookmarked',
          );
        } else {
          debugPrint('❌ Failed fetching bookmarks: ${res.body}');
        }
      } catch (e) {
        debugPrint('🔥 Error fetching bookmark status: $e');
      }
    }

    Future<void> toggleBookmark(int postId) async {
      if (token == null || currentUserId == null) return;

      try {
        if (!isBookmarked) {
          final res = await http.post(
            Uri.parse('${ApiConfig.baseUrl}/user/bookmark/$postId'),
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
            },
            body: jsonEncode({"action": 1}),
          );
          if (res.statusCode == 201 && mounted)
            setState(() => isBookmarked = true);
          debugPrint(
            '📌 Add bookmark response: ${res.statusCode}, body: ${res.body}',
          );
        } else {
          final res = await http.delete(
            Uri.parse('${ApiConfig.baseUrl}/user/bookmark/$postId'),
            headers: {"Authorization": "Bearer $token"},
          );
          if (res.statusCode == 200 && mounted)
            setState(() => isBookmarked = false);
          debugPrint(
            '📌 Remove bookmark response: ${res.statusCode}, body: ${res.body}',
          );
        }
      } catch (e) {
        debugPrint('🔥 Error toggling bookmark: $e');
      }
    }

    Future<void> fetchPostDetail() async {
      setState(() => isLoading = true);

      try {
        // ดึง users
        Map<String, dynamic> usersMap = {};
        try {
          final userResponse = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/users'),
          );
          if (userResponse.statusCode == 200) {
            usersMap = json.decode(userResponse.body) as Map<String, dynamic>;
          }
        } catch (e) {
          debugPrint('❌ Error fetching users: $e');
        }

        // ดึงข้อมูลโพสต์เดียว
        final url = Uri.parse("${ApiConfig.baseUrl}/posts/${widget.postId}");
        final response = await http.get(
          url,
          headers: {"Content-Type": "application/json"},
        );

        if (response.statusCode == 200) {
          final value = json.decode(response.body);

          // เตรียมข้อมูลโพสต์
          final fileName = value['img']?.toString();
          final imageUrl = (fileName != null && fileName.isNotEmpty)
              ? "${ApiConfig.baseUrl}/images/$fileName"
              : null;

          // ดึง pfimage ของเจ้าของโพสต์
          final userId = value['userID'].toString();
          String pfImage = '${ApiConfig.baseUrl}/images/default.jpg';
          if (usersMap.containsKey(userId)) {
            final user = usersMap[userId];
            if (user['pfimage'] != null &&
                user['pfimage'].toString().isNotEmpty) {
              pfImage = '${ApiConfig.baseUrl}/images/${user['pfimage']}';
            }
          }

          setState(() {
            isLoading = false;
            comments = [];
            widget.pfImage == pfImage;
            widget.text == value['text'];
            widget.image == imageUrl;
          });

          fetchComments();
          fetchLikeStatus(); // ดึง Like ทันที
        } else {
          throw Exception("โพสต์ไม่เจอ");
        }
      } catch (e) {
        debugPrint("❌ Error fetching post detail: $e");
        setState(() => isLoading = false);
      }
    }

    Future<void> fetchComments() async {
      setState(() => isLoading = true);
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');

        final url = Uri.parse('${ApiConfig.baseUrl}/comments/${widget.postId}');
        final response = await http.get(
          url,
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
        );

        if (response.statusCode == 200) {
          final Map<String, dynamic> data = json.decode(response.body) ?? {};
          final commentsData = Map<String, dynamic>.from(data['comments'] ?? {});
          List<Map<String, dynamic>> loadedComments = [];

          for (var entry in commentsData.entries) {
            final commentMap = Map<String, dynamic>.from(entry.value);
            final userId = commentMap['userID'].toString();
            String pfImageUrl = '${ApiConfig.baseUrl}/images/default.png';
            try {
              final userRes = await http.get(
                Uri.parse('${ApiConfig.baseUrl}/users/$userId'),
                headers: {
                  "Authorization": "Bearer $token",
                  "Content-Type": "application/json",
                },
              );
              if (userRes.statusCode == 200) {
                final userData = json.decode(userRes.body);
                if (userData['pfimage'] != null &&
                    userData['pfimage'].toString().isNotEmpty) {
                  pfImageUrl =
                      '${ApiConfig.baseUrl}/images/${userData['pfimage']}';
                }
              }
            } catch (e) {
              debugPrint("❌ Error fetching user $userId: $e");
            }

            loadedComments.add({
              "commentId": commentMap['commentId'],
              "userID": userId,
              "text": commentMap['text'],
              "pfImage": pfImageUrl,
              "createdAt": commentMap['createdAt'],
            });
          }

          setState(() {
            comments = loadedComments;
            isLoading = false;
          });
        } else {
          setState(() => isLoading = false);
        }
      } catch (e) {
        setState(() => isLoading = false);
        debugPrint("❌ Error fetching comments: $e");
      }
    }

    Future<int?> getUserIdFromToken() async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) return null;
      try {
        final parts = token.split('.');
        final payload = utf8.decode(
          base64Url.decode(base64Url.normalize(parts[1])),
        );
        final Map<String, dynamic> payloadMap = jsonDecode(payload);
        final idValue = payloadMap['user_id'];
        if (idValue is int) return idValue;
        if (idValue is String) return int.tryParse(idValue);
        return null;
      } catch (e) {
        return null;
      }
    }

    Future<void> _sendChatRequest(int targetUserId) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        if (token == null) return;

        final url = Uri.parse('${ApiConfig.baseUrl}/chat/request');
        await http.post(
          url,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode({'receiverId': targetUserId}),
        );
      } catch (e) {
        debugPrint('❌ Error sending chat request: $e');
      }
    }

    // =================== Like Logic ===================
    Future<void> fetchLikeStatus() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        final currentUserId = await getUserIdFromToken();

        if (token == null || currentUserId == null) {
          debugPrint('❌ No token or userId found');
          return;
        }

        final url = Uri.parse('${ApiConfig.baseUrl}/likes/${widget.postId}');
        debugPrint('📡 Fetching like status from $url');

        final res = await http.get(
          url,
          headers: {'Authorization': 'Bearer $token'},
        );

        debugPrint('→ likes status: ${res.statusCode}');
        debugPrint('→ likes body: ${res.body}');

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);

          // ใช้ userLiked จาก API โดยตรง
          final int newLikeCount = data['likeCount'] ?? data['count'] ?? 0;
          final bool userLiked = data['userLiked'] ?? false;

          setState(() {
            likeCount = newLikeCount;
            isLiked = userLiked;
          });

          debugPrint('✅ Updated likeCount=$likeCount, isLiked=$isLiked');
        } else {
          debugPrint(
            '❌ Failed to fetch like status (${res.statusCode}): ${res.body}',
          );
        }
      } catch (e) {
        debugPrint('🔥 Error fetching like status: $e');
      }
    }

    Future<void> toggleLike() async {
      try {
        // ดึง token และ userId ก่อนทุกครั้ง
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        final currentUserId = await getUserIdFromToken();

        if (token == null || currentUserId == null) {
          debugPrint('❌ No token or userId found');
          return;
        }

        final action = isLiked ? 0 : 1;
        final res = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/like'),
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token",
          },
          body: jsonEncode({"postID": widget.postId, "action": action}),
        );

        if (res.statusCode == 200) {
          setState(() {
            isLiked = !isLiked;
            likeCount += isLiked ? 1 : -1;
          });
          debugPrint('🟢 Like toggled: isLiked=$isLiked, likeCount=$likeCount');
        } else {
          debugPrint('❌ Like toggle failed: ${res.body}');
        }
      } catch (e) {
        debugPrint('🔥 Error toggling like: $e');
      }
    }

    void showMoreMenu(BuildContext context) async {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');

      int currentUserId = 0;
      int role = 1;

      // อ่าน userId และ role จาก token
      if (token != null) {
        try {
          final parts = token.split('.');
          final payload = utf8.decode(
            base64Url.decode(base64Url.normalize(parts[1])),
          );
          final Map<String, dynamic> payloadMap = jsonDecode(payload);
          currentUserId = payloadMap['user_id'] is int
              ? payloadMap['user_id']
              : int.tryParse(payloadMap['user_id'].toString()) ?? 0;

          if (payloadMap['role'] is int) {
            role = payloadMap['role'];
          } else if (payloadMap['role'] is Map &&
              payloadMap['role'].containsKey('Value')) {
            role = int.tryParse(payloadMap['role']['Value'].toString()) ?? 1;
          }
        } catch (e) {
          debugPrint('❌ Error decoding token: $e');
        }
      }

      debugPrint(
        '🟢 currentUserId=$currentUserId, postUserId=${widget.postUserId}, role=$role',
      );

      final renderBox = _moreKey.currentContext!.findRenderObject() as RenderBox;
      final offset = renderBox.localToGlobal(Offset.zero);

      List<PopupMenuEntry<String>> menuItems = [];

      if (widget.postUserId == currentUserId) {
        menuItems.add(
          const PopupMenuItem(
            value: 'edit',
            child: Text('Edit', style: TextStyle(color: Colors.blue)),
          ),
        );
        menuItems.add(
          const PopupMenuItem(
            value: 'delete',
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        );
      } else {
        if (role == 2) {
          // admin
          menuItems.add(
            const PopupMenuItem(
              value: 'admin_delete',
              child: Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          );
        } else {
          // ผู้ใช้ทั่วไป
          menuItems.add(
            const PopupMenuItem(
              value: 'report',
              child: Text('Report', style: TextStyle(color: Colors.red)),
            ),
          );
        }
      }

      final result = await showMenu(
        context: context,
        position: RelativeRect.fromLTRB(
          offset.dx,
          offset.dy + renderBox.size.height,
          0,
          0,
        ),
        items: menuItems,
      );

      if (result == null) return;

      switch (result) {
        case 'edit':
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => EditPostPage(
                postId: widget.postId,
                initialText: widget.text,
                initialCategory: widget.categoryName,
                initialImage: widget.image,
              ),
            ),
          );
          break;
        case 'delete':
          deletePost(widget.postId);
          break;
        case 'report':
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ReportPage(postId: widget.postId)),
          );

          break;
        case 'admin_delete':
          final reason = await showDialogAdmin(context);
          if (reason != null && reason.isNotEmpty) {
            await deletePostAsAdmin(widget.postId, reason, token!);
          }
          break;
      }
    }

    // ฟังก์ชัน Dialog สำหรับ admin
    Future<String?> showDialogAdmin(BuildContext context) async {
      String dropdownValue = 'Scam';
      return await showDialog<String>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Reason for Deletion'),
          content: StatefulBuilder(
            builder: (c, setState) => DropdownButtonFormField<String>(
              value: dropdownValue,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              onChanged: (v) => setState(() => dropdownValue = v ?? 'Scam'),
              items: [
                'Scam',
                'Bullying',
                'Suicide',
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, dropdownValue),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      );
    }

    // ฟังก์ชันลบโพสต์สำหรับ admin
    Future<void> deletePostAsAdmin(
      int postId,
      String reason,
      String token,
    ) async {
      try {
        final url = Uri.parse('${ApiConfig.baseUrl}/delete/$postId');
        final res = await http.delete(
          url,
          headers: {
            "Authorization": "Bearer $token",
            "Content-Type": "application/json",
          },
          body: jsonEncode({'reason': reason}),
        );

        if (res.statusCode == 200) {
          debugPrint('✅ Admin deleted post: $reason');
          if (context.mounted) Navigator.pop(context);
        } else {
          debugPrint('❌ Admin delete failed: ${res.body}');
        }
      } catch (e) {
        debugPrint('❌ Error admin delete: $e');
      }
    }

    Future<void> deletePost(int postId) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('token');
        if (token == null) return;

        final url = Uri.parse('${ApiConfig.baseUrl}/delete/$postId');
        final response = await http.delete(
          url,
          headers: {"Authorization": "Bearer $token"},
        );

        if (response.statusCode == 200) {
          if (context.mounted) {
            Navigator.pop(context);
          }
        } else {
          debugPrint('❌ Failed to delete post: ${response.body}');
        }
      } catch (e) {
        debugPrint('❌ Error deleting post: $e');
      }
    }

   Future<void> sendComment(String text) async {
  if (text.isEmpty) return;

  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;

    final url = Uri.parse('${ApiConfig.baseUrl}/comments/${widget.postId}');
    final response = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: json.encode({"text": text}), // ส่ง text ตาม API
    );

    if (response.statusCode == 201) {
      _commentController.clear();
      await fetchComments(); // รีเฟรชคอมเมนต์
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Comment added successfully')),
      );
    } else {
      debugPrint('❌ Failed to send comment: ${response.body}');
    }
  } catch (e) {
    debugPrint('🔥 Error sending comment: $e');
  }
}


    @override
    Widget build(BuildContext context) {
      return Scaffold(
        appBar: AppBar(
          title: Padding(
            padding: const EdgeInsets.only(left: 140),
            child: Image.asset('assets/images/dindin.png', width: 40),
          ),
          backgroundColor: Colors.white,
        ),
        body: Container(
          color: Colors.white,
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Expanded(
                child: isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // โพสต์หลัก
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GestureDetector(
                                  key: _profileKey,
                                  onTap: () async {
                                    final currentUserId =
                                        await getUserIdFromToken();
                                    if (currentUserId == null ||
                                        currentUserId == widget.postUserId)
                                      return;

                                    final renderBox =
                                        _profileKey.currentContext!
                                                .findRenderObject()
                                            as RenderBox;
                                    final offset = renderBox.localToGlobal(
                                      Offset.zero,
                                    );

                                    final result = await showMenu<String>(
                                      context: context,
                                      position: RelativeRect.fromLTRB(
                                        offset.dx,
                                        offset.dy + renderBox.size.height,
                                        offset.dx + renderBox.size.width,
                                        offset.dy,
                                      ),
                                      items: [
                                        const PopupMenuItem(
                                          value: 'request',
                                          child: Text(
                                            'Send Chat Request',
                                            style: TextStyle(color: Colors.blue),
                                          ),
                                        ),
                                      ],
                                    );

                                    if (result == 'request') {
                                      _sendChatRequest(widget.postUserId);
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text(
                                            'Request sent successfully',
                                          ),
                                        ),
                                      );
                                    }
                                  },
                                  child: CircleAvatar(
                                    backgroundImage: widget.pfImage.isNotEmpty
                                        ? NetworkImage(widget.pfImage)
                                        : AssetImage(
                                                '${ApiConfig.baseUrl}/images/default.png',
                                              )
                                              as ImageProvider,
                                    radius: 30,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 5),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              widget.categoryName,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                              ),
                                            ),
                                            GestureDetector(
                                              key: _moreKey,
                                              onTap: () => showMoreMenu(context),
                                              child: const Icon(
                                                Icons.more_vert_outlined,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 5),
                                        Text(widget.text),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            if (widget.image?.isNotEmpty == true)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 5),
                                child: Image.network(
                                  widget.image!,
                                  fit: BoxFit.cover,
                                ),
                              ),
                            const SizedBox(height: 9),
                            Text(
                              DateFormat(
                                'kk:mm – yyyy-MM-dd',
                              ).format(DateTime.now()),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      onPressed: toggleLike, // ใช้ logic ใหม่
                                      icon: Icon(
                                        Icons.favorite,
                                        color: isLiked
                                            ? Colors.red
                                            : Colors.grey[700],
                                      ),
                                    ),
                                    Text(likeCount.toString()),
                                    IconButton(
                                      onPressed: () {},
                                      icon: Icon(
                                        Icons.comment,
                                        size: 25,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                    Text(widget.commentCount.toString()),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(right: 20),
                                  child: Row(
                                    children: [
                                      IconButton(
                                        onPressed: () async {
                                          debugPrint(
                                            '🔹 Bookmark pressed. Current status: $isBookmarked',
                                          );
                                          await toggleBookmark(widget.postId);
                                          debugPrint(
                                            '🔹 After toggle, new status: $isBookmarked',
                                          );
                                        },
                                        icon: Icon(
                                          isBookmarked
                                              ? Icons.bookmark
                                              : Icons.bookmark_border,
                                          color: isBookmarked
                                              ? Colors.amber
                                              : Colors.grey[900],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            // แสดง comments
                            ListView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              itemCount: comments.length,
                              itemBuilder: (context, index) {
                                final comment = comments[index];

                                return Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 15,
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          CircleAvatar(
                                            radius: 25,
                                            backgroundColor: Colors.grey[200],
                                            backgroundImage:
                                                comment['pfImage'] != null
                                                ? NetworkImage(comment['pfImage'])
                                                : AssetImage(
                                                        '${ApiConfig.baseUrl}/images/default.png',
                                                      )
                                                      as ImageProvider,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  comment['text'] ?? '',
                                                  style: const TextStyle(
                                                    fontSize: 16,
                                                  ),
                                                ),
                                                const SizedBox(height: 6),
                                                Text(
                                                  DateFormat(
                                                    'yyyy-MM-dd kk:mm',
                                                  ).format(
                                                    DateTime.tryParse(
                                                          comment['createdAt'] ??
                                                              '',
                                                        ) ??
                                                        DateTime.now(),
                                                  ),
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[600],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(height: 1),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _commentController,
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: () {
                      sendComment(_commentController.text);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
  }
