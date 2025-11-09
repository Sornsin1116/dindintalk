import 'dart:async';
import 'dart:convert';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/home/fullpost.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'editpost.dart';

class PostInfo extends StatefulWidget {
  final int postId;
  final String pfImage;
  final String text;
  final String? image;
  final int catId;
  final String categoryName;
  final int postUserId;
  final int likeCount;
  final int commentCount;
  final VoidCallback? onDelete;
  final bool isLiked;

  const PostInfo({
    super.key,
    required this.postId,
    required this.pfImage,
    required this.text,
    this.image,
    required this.catId,
    required this.categoryName,
    required this.postUserId,
    required this.likeCount,
    required this.commentCount,
    this.onDelete,
    this.isLiked = false,
  });

  @override
  State<PostInfo> createState() => _PostInfoState();
}

class _PostInfoState extends State<PostInfo> {
  bool isBookmarked = false;
  bool isLiked = false;
  late int likeCount = 0;
  int? currentUserId;
  int role = 1; // อ่านจาก token
  String? token;
  late int commentCount = 0;

  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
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
    role = await getRoleFromToken();

    likeCount = widget.likeCount;
    commentCount = widget.commentCount; // เริ่มต้น
    isLiked = widget.isLiked;

    await fetchBookmarkStatus();
    await fetchLikeStatus();
    await fetchCommentCount(); // fetch ครั้งแรก

    debugPrint('✅ initUser completed, starting periodic refresh');

    // เริ่ม Timer หลังค่าทุกอย่างพร้อม
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      debugPrint('⏱ Timer tick ${DateTime.now()}');
      if (!mounted) return;

      try {
        await fetchLikeStatus();
        await fetchBookmarkStatus();
        await fetchCommentCount();
      } catch (e) {
        debugPrint('🔥 Error in periodic refresh: $e');
      }
    });
  }

  Future<void> fetchCommentCount() async {
    if (token == null) return;
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/comments/count/${widget.postId}'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        int newCount = 0;

        // รองรับหลายรูปแบบของ response
        if (data is Map<String, dynamic>) {
          newCount = data['count'] ?? data['total'] ?? 0;
        } else if (data is int) {
          newCount = data;
        }

        if (!mounted) return;
        setState(() => commentCount = newCount);
        debugPrint('🔹 Updated commentCount=$commentCount');
      }
    } catch (e) {
      debugPrint('🔥 Error fetching comment count: $e');
    }
  }

  Future<int?> getUserIdFromToken() async {
    if (token == null) return null;
    try {
      final parts = token!.split('.');
      if (parts.length != 3) return null;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      final Map<String, dynamic> payloadMap = jsonDecode(payload);
      final idValue =
          payloadMap['user_id'] ?? payloadMap['id'] ?? payloadMap['userID'];
      if (idValue is int) return idValue;
      if (idValue is String) return int.tryParse(idValue);
      return null;
    } catch (e) {
      debugPrint('Error decoding token: $e');
      return null;
    }
  }

  Future<int> getRoleFromToken() async {
    if (token == null) return 1;
    try {
      final parts = token!.split('.');
      if (parts.length != 3) return 1;
      final payload = utf8.decode(
        base64Url.decode(base64Url.normalize(parts[1])),
      );
      debugPrint('Token payload: $payload');
      final Map<String, dynamic> payloadMap = jsonDecode(payload);
      final roleValue = payloadMap['role'];
      if (roleValue is int) return roleValue;
      if (roleValue is String) return int.tryParse(roleValue) ?? 1;
      if (roleValue is Map && roleValue.containsKey('Value')) {
        return roleValue['Value'] is int
            ? roleValue['Value']
            : int.tryParse(roleValue['Value'].toString()) ?? 1;
      }
      return 1;
    } catch (e) {
      debugPrint('Error decoding role from token: $e');
      return 1;
    }
  }

  Future<void> fetchLikeStatus() async {
    if (token == null || currentUserId == null) return;
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/likes/${widget.postId}');
      debugPrint('📡 Fetching like status from $url');
      final res = await http.get(
        url,
        headers: {'Authorization': 'Bearer $token'},
      );

      debugPrint('→ likes status: ${res.statusCode}');
      debugPrint('→ likes body: ${res.body}');

      if (res.statusCode == 200) {
        final dynamic dataRaw = jsonDecode(res.body);

        int newLikeCount = 0;
        bool userLiked = false;

        // ถ้า response เป็น number หรือ string ที่เป็นจำนวน
        if (dataRaw is int) {
          newLikeCount = dataRaw;
        } else if (dataRaw is String) {
          newLikeCount = int.tryParse(dataRaw) ?? 0;
        } else if (dataRaw is Map<String, dynamic>) {
          final data = dataRaw;

          // common fields
          if (data.containsKey('count')) {
            newLikeCount = (data['count'] is int)
                ? data['count']
                : int.tryParse(data['count'].toString()) ?? 0;
          }
          if (data.containsKey('likeCount')) {
            newLikeCount = (data['likeCount'] is int)
                ? data['likeCount']
                : int.tryParse(data['likeCount'].toString()) ?? newLikeCount;
          }

          if (data.containsKey('userLiked')) {
            userLiked = data['userLiked'] == true;
          }

          // รูปแบบที่มี map ของ likes: { "5": true, "8": true }
          if (data.containsKey('likes')) {
            final likes = data['likes'];
            if (likes is Map) {
              newLikeCount = likes.length;
              final key = currentUserId.toString();
              if (likes.containsKey(key)) {
                userLiked = likes[key] == true;
              } else if (likes.containsKey(currentUserId)) {
                userLiked = likes[currentUserId] == true;
              } else {
                // ถ้า map value เป็น nested map e.g. likes: { "10": { "5": true, ... } }
                // เราจะพยายามหา key ที่ตรงกับ postId แล้วตรวจในนั้น
                if (likes.containsKey(widget.postId.toString())) {
                  final inner = likes[widget.postId.toString()];
                  if (inner is Map) {
                    newLikeCount = inner.length;
                    userLiked = inner.containsKey(currentUserId.toString())
                        ? inner[currentUserId.toString()] == true
                        : false;
                  }
                }
              }
            } else if (likes is List) {
              newLikeCount = likes.length;
              userLiked =
                  likes.contains(currentUserId) ||
                  likes.contains(currentUserId.toString());
            }
          }

          // ถ้า server ส่งมาเป็น map top-level ที่มี userId => true
          // ให้ลองนับค่าที่เป็น true และตรวจหา currentUserId
          if (newLikeCount == 0 &&
              (data.keys.any((k) => int.tryParse(k) != null || k == 'likes'))) {
            int cnt = 0;
            bool found = false;
            data.forEach((k, v) {
              if (v == true) cnt++;
              if ((k == currentUserId.toString() || k == currentUserId) &&
                  v == true)
                found = true;
            });
            if (cnt > 0) newLikeCount = cnt;
            if (found) userLiked = true;
          }
        }

        // อัพเดต state เฉพาะเมื่อ mounted
        if (!mounted) return;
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
    if (token == null || currentUserId == null) return;
    final action = isLiked ? 0 : 1;
    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/like'),
        headers: {
          "Content-Type": "application/json",
          "Authorization": "Bearer $token",
        },
        body: jsonEncode({"postID": widget.postId, "action": action}),
      );

      debugPrint('→ toggle like status: ${res.statusCode}');
      debugPrint('→ toggle like body: ${res.body}');

      if (res.statusCode == 200 || res.statusCode == 201) {
        // ถ้า server คืนค่า updated info ให้ใช้ค่าเหล่านั้น (ปลอดภัยกว่าเดา)
        try {
          final dynamic dataRaw = jsonDecode(res.body);
          int newLikeCount = likeCount;
          bool userLiked = isLiked;

          if (dataRaw is Map<String, dynamic>) {
            if (dataRaw.containsKey('count')) {
              newLikeCount = (dataRaw['count'] is int)
                  ? dataRaw['count']
                  : int.tryParse(dataRaw['count'].toString()) ?? newLikeCount;
            }
            if (dataRaw.containsKey('likeCount')) {
              newLikeCount = (dataRaw['likeCount'] is int)
                  ? dataRaw['likeCount']
                  : int.tryParse(dataRaw['likeCount'].toString()) ??
                        newLikeCount;
            }
            if (dataRaw.containsKey('userLiked')) {
              userLiked = dataRaw['userLiked'] == true;
            }

            // ถ้ามี likes map/array ก็พยายามอ่านจากมัน
            if (dataRaw.containsKey('likes')) {
              final likes = dataRaw['likes'];
              if (likes is Map) {
                newLikeCount = likes.length;
                userLiked = likes.containsKey(currentUserId.toString())
                    ? likes[currentUserId.toString()] == true
                    : userLiked;
              } else if (likes is List) {
                newLikeCount = likes.length;
                userLiked =
                    likes.contains(currentUserId) ||
                    likes.contains(currentUserId.toString());
              }
            }
          } else if (dataRaw is int) {
            newLikeCount = dataRaw;
            userLiked = action == 1;
          }

          if (!mounted) return;
          setState(() {
            likeCount = newLikeCount;
            isLiked = userLiked;
          });
        } catch (e) {
          // ถ้า parse ไม่ได้ ให้ fallback เป็น toggle local (แต่หลังจากนั้น fetch status จะมาอัพเดตจริง)
          debugPrint(
            'Error parsing toggle response: $e — fallback to local toggle',
          );
          if (!mounted) return;
          setState(() {
            isLiked = !isLiked;
            likeCount = isLiked
                ? likeCount + 1
                : (likeCount > 0 ? likeCount - 1 : 0);
          });
        }
      } else {
        debugPrint('Like toggle failed: ${res.body}');
      }
    } catch (e) {
      debugPrint('Error toggling like: $e');
    } finally {
      // หลัง toggle ให้รีเฟรชสถานะจาก server อีกครั้งเพื่อความถูกต้อง
      await fetchLikeStatus();
    }
  }

  Future<void> checkBookmarkStatus() async {
    if (token == null) return;
    try {
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/user/bookmark/${widget.postId}'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (!mounted) return;
        setState(() => isBookmarked = data['bookmarked'] ?? false);
      }
    } catch (e) {
      debugPrint('Bookmark status error: $e');
    }
  }

  Future<void> toggleBookmark(int postId) async {
    if (token == null || currentUserId == null) {
      debugPrint('⚠️ toggleBookmark: token or currentUserId is null');
      return;
    }
    try {
      if (!isBookmarked) {
        debugPrint('📌 Adding bookmark for postId=$postId');
        final res = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/user/bookmark/$postId'),
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token",
          },
          body: jsonEncode({"action": 1}),
        );
        debugPrint(
          '📌 Add bookmark response: ${res.statusCode}, body: ${res.body}',
        );
        if (res.statusCode == 201 && mounted)
          setState(() => isBookmarked = true);
      } else {
        debugPrint('📌 Removing bookmark for postId=$postId');
        final res = await http.delete(
          Uri.parse('${ApiConfig.baseUrl}/user/bookmark/$postId'),
          headers: {"Authorization": "Bearer $token"},
        );
        debugPrint(
          '📌 Remove bookmark response: ${res.statusCode}, body: ${res.body}',
        );
        if (res.statusCode == 200 && mounted)
          setState(() => isBookmarked = false);
      }
    } catch (e) {
      debugPrint('🔥 Error toggling bookmark: $e');
    }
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

        // ตรวจว่ามี list ของ bookmarks อยู่ใน key "bookmarks"
        List<dynamic> bookmarksList = [];
        if (dataRaw is List) {
          bookmarksList = dataRaw;
        } else if (dataRaw is Map<String, dynamic> &&
            dataRaw.containsKey('bookmarks')) {
          bookmarksList = dataRaw['bookmarks'];
        } else {
          debugPrint('❌ Unexpected bookmark response: $dataRaw');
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

  // Future<void> toggleBookmark() async {
  //   if (token == null) return;
  //   try {
  //     final url = '${ApiConfig.baseUrl}/user/bookmark/${widget.postId}';
  //     http.Response res;
  //     if (isBookmarked) {
  //       res = await http.delete(
  //         Uri.parse(url),
  //         headers: {'Authorization': 'Bearer $token'},
  //       );
  //       if (res.statusCode == 200 && mounted)
  //         setState(() => isBookmarked = false);
  //     } else {
  //       res = await http.post(
  //         Uri.parse(url),
  //         headers: {'Authorization': 'Bearer $token'},
  //       );
  //       if (res.statusCode == 201 && mounted)
  //         setState(() => isBookmarked = true);
  //     }
  //   } catch (e) {
  //     debugPrint('Bookmark toggle error: $e');
  //   }
  // }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ViewFullpost(
              postId: widget.postId,
              pfImage: widget.pfImage,
              text: widget.text,
              image: widget.image,
              catId: widget.catId,
              categoryName: widget.categoryName,
              likeCount: likeCount,
              commentCount: commentCount,
              postUserId: widget.postUserId,
            ),
          ),
        );
      },
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: CircleAvatar(
                  radius: 33,
                  backgroundImage: NetworkImage(widget.pfImage),
                  onBackgroundImageError: (_, __) {},
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 15, bottom: 5),
                          child: Text(
                            widget.categoryName,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTapDown: (details) {
                            showMoreMenu(context, details.globalPosition);
                          },
                          child: const Icon(Icons.more_vert_outlined),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: Text(
                        widget.text,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                    if (widget.image?.isNotEmpty == true)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Image.network(
                          widget.image!,
                          width: 300,
                          height: 150,
                          fit: BoxFit.cover,
                          errorBuilder: (c, e, s) => const Icon(
                            Icons.broken_image,
                            size: 50,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              onPressed: toggleLike,
                              icon: Icon(
                                Icons.favorite,
                                color: isLiked ? Colors.red : Colors.grey[700],
                              ),
                            ),
                            Text(likeCount.toString()),
                            IconButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ViewFullpost(
                                      postId: widget.postId,
                                      pfImage: widget.pfImage,
                                      text: widget.text,
                                      image: widget.image,
                                      catId: widget.catId,
                                      categoryName: widget.categoryName,
                                      likeCount: likeCount,
                                      commentCount: commentCount,
                                      postUserId: widget.postUserId,
                                    ),
                                  ),
                                );
                              },
                              icon: Icon(
                                Icons.comment,
                                size: 25,
                                color: Colors.grey[700],
                              ),
                            ),
                            Text(commentCount.toString()),
                          ],
                        ),
                        Row(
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
                                    : Colors.grey[700],
                                size: 25,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(),
        ],
      ),
    );
  }

  // ---------------------------------------------
  // menu + delete for admin
  // ---------------------------------------------
  void showMoreMenu(BuildContext context, Offset offset) async {
    debugPrint(
      '🟢 currentUserId=$currentUserId, postUserId=${widget.postUserId}, role=$role',
    );

    List<PopupMenuEntry<String>> items = [];

    if (currentUserId == widget.postUserId) {
      items.add(
        const PopupMenuItem(
          value: 'edit',
          child: Text('Edit', style: TextStyle(color: Colors.blue)),
        ),
      );
      items.add(
        const PopupMenuItem(
          value: 'delete',
          child: Text('Delete', style: TextStyle(color: Colors.red)),
        ),
      );
    } else {
      if (role == 1)
        items.add(
          const PopupMenuItem(
            value: 'report',
            child: Text('Report', style: TextStyle(color: Colors.red)),
          ),
        );
      if (role == 2)
        items.add(
          const PopupMenuItem(
            value: 'admin_delete',
            child: Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        );
    }

    final result = await showMenu(
      context: context,
      position: RelativeRect.fromLTRB(offset.dx, offset.dy, 0, 0),
      items: items,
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
        final confirm = await showDialogDelete(context);
        if (confirm == 'deleted' && widget.onDelete != null) widget.onDelete!();
        break;
      case 'report':
        final result = await showDialogReport(context);
        if (result != null && result.isNotEmpty) await reportPost(result);
        break;
      case 'admin_delete':
        final reason = await showDialogAdmin(context);
        if (reason != null && reason.isNotEmpty) {
          await deletePostAsAdmin(reason);
          if (widget.onDelete != null) widget.onDelete!();
        }
        break;
    }
  }

  Future<String?> showDialogDelete(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    return await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              if (token == null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Token not found')),
                );
                Navigator.pop(context);
                return;
              }

              try {
                final res = await http.delete(
                  Uri.parse('${ApiConfig.baseUrl}/delete/${widget.postId}'),
                  headers: {'Authorization': 'Bearer $token'},
                );

                if (res.statusCode == 200) {
                  final data = jsonDecode(res.body);
                  debugPrint('✅ Delete success: ${data['message']}');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Post deleted successfully')),
                  );
                  Navigator.pop(context, 'deleted');
                } else {
                  debugPrint('❌ Delete failed: ${res.body}');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Delete failed: ${res.body}')),
                  );
                  Navigator.pop(context);
                }
              } catch (e) {
                debugPrint('❌ Delete error: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Error deleting post: $e')),
                );
                Navigator.pop(context);
              }
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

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
                          'Bullying',
                          'Spam',
                          'Suicide',
                          'Violence',
                          'Sexual acticvity',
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

  Future<String?> showDialogReport(BuildContext context) async {
    String dropdownValue = 'Scam';
    String details = '';
    return await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Report Post'),
        content: StatefulBuilder(
          builder: (c, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: dropdownValue,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Reason',
                ),
                onChanged: (v) => setState(() => dropdownValue = v ?? 'Scam'),
                items:
                    [
                          'Scam',
                          'Bullying',
                          'Suicide',
                          'All',
                          'Bullying',
                          'Spam',
                          'Suicide',
                          'Violence',
                          'Sexual acticvity',
                          'Others',
                        ]
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
              ),
              const SizedBox(height: 10),
              TextFormField(
                onChanged: (v) => details = v,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Details (optional)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, '$dropdownValue|$details'),
            child: const Text('Report', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> reportPost(String reasonAndDetails) async {
    if (token == null) {
      debugPrint('❌ Token is null, cannot report post');
      return;
    }

    final parts = reasonAndDetails.split('|');
    final reason = parts[0];
    final details = parts.length > 1 ? parts[1] : '';

    debugPrint('🟢 Reporting post:');
    debugPrint('Post ID: ${widget.postId}');
    debugPrint('Post Text: ${widget.text}');
    debugPrint('Category: ${widget.categoryName}');
    debugPrint('Post User ID: ${widget.postUserId}');
    debugPrint('Reason: $reason, Details: $details');
    debugPrint('Token: $token');

    try {
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/report/${widget.postId}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'reason': reason, 'details': details}),
      );

      debugPrint('🔹 Response status: ${res.statusCode}');
      debugPrint('🔹 Response body: ${res.body}');

      if (res.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted successfully')),
        );
      } else {
        final data = jsonDecode(res.body);
        debugPrint('❌ Report failed: ${res.body}');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report failed: ${data['error'] ?? res.body}'),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Report error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error reporting post: $e')));
    }
  }

  Future<void> deletePostAsAdmin(String reason) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (token == null) return;

    try {
      final res = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/delete/${widget.postId}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'reason': reason}),
      );

      if (res.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Admin deleted post successfully')),
        );
        debugPrint('✅ Admin deleted post: ${res.body}');
        if (widget.onDelete != null) widget.onDelete!(); // อัพเดต UI
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Admin delete failed: ${res.body}')),
        );
        debugPrint('❌ Admin delete failed: ${res.body}');
      }
    } catch (e) {
      debugPrint('❌ Admin delete error: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting post: $e')));
    }
  }
}
