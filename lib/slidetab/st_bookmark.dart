import 'dart:convert';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/home/postInfo.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class StBookmark extends StatefulWidget {
  const StBookmark({super.key});

  @override
  State<StBookmark> createState() => _StBookmarkState();
}

class _StBookmarkState extends State<StBookmark> {
  List<Map<String, dynamic>> posts = [];
  String? token;
  int? userId;

  @override
  void initState() {
    super.initState();
    loadTokenAndFetchBookmarks();
  }

  Future<void> loadTokenAndFetchBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final storedToken = prefs.getString('token');

    if (storedToken == null || storedToken.isEmpty) {
      print('⚠️ Token is null or empty');
      return;
    }

    token = storedToken;

    try {
      final parts = token!.split('.');
      if (parts.length != 3) {
        print('⚠️ Invalid token format');
        return;
      }

      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final payloadMap =
          json.decode(utf8.decode(base64Url.decode(normalized)));

      userId = int.tryParse(payloadMap['user_id'].toString());
      print('✅ Decoded userId: $userId');

      await fetchBookmarksForUser();
    } catch (e) {
      print('⚠️ Error decoding token: $e');
    }
  }

  Future<void> fetchBookmarksForUser() async {
    if (userId == null) return;

    try {
      // 1. ดึง users
      Map<String, dynamic> usersMap = {};
      final userResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/users'));
      if (userResponse.statusCode == 200) {
        usersMap = json.decode(userResponse.body) as Map<String, dynamic>;
      }

      // 2. ดึง bookmarks
      final bookmarkResp = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/user/bookmarks'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (bookmarkResp.statusCode != 200) {
        print("❌ Failed to load bookmarks: ${bookmarkResp.statusCode}");
        return;
      }

      final List<dynamic> bookmarkData =
          json.decode(bookmarkResp.body)['bookmarks'] ?? [];

      // 3. filter เฉพาะ bookmark ของ user
      final userBookmarks = bookmarkData
          .where((b) => b['userID'].toString() == userId.toString())
          .toList();

      if (userBookmarks.isEmpty) {
        setState(() {
          posts = [];
        });
        return;
      }

      // 4. ดึงโพสต์แต่ละ bookmark
      List<Map<String, dynamic>> tempPosts = [];
      for (var bm in userBookmarks) {
        final postId = bm['postId'];
        final postResp = await http.get(Uri.parse('${ApiConfig.baseUrl}/posts/$postId'));

        if (postResp.statusCode != 200) continue;
        final value = json.decode(postResp.body);

        // รูปโพสต์
        final fileName = value['img']?.toString();
        final imageUrl = (fileName != null && fileName.isNotEmpty)
            ? "${ApiConfig.baseUrl}/images/$fileName"
            : null;

        // pfimage
        final uid = value['userID'].toString();
        String pfImage = '${ApiConfig.baseUrl}/images/default.jpg';
        if (usersMap.containsKey(uid)) {
          final user = usersMap[uid];
          if (user['pfimage'] != null && user['pfimage'].toString().isNotEmpty) {
            pfImage = '${ApiConfig.baseUrl}/images/${user['pfimage']}';
          }
        }

        tempPosts.add({
          "postId": value['postId'],
          "Pfimage": pfImage,
          "text": value['text'],
          "image": imageUrl,
          "catId": value['Catid'],
          "categoryName": _getCategoryName(value['Catid']),
          "userRole": 1,
          "postUserId": int.tryParse(uid) ?? 0,
          "likeCount": value['likeCount'] ?? 0,
          "commentCount": value['commentCount'] ?? 0,
        });
      }

      setState(() {
        posts = tempPosts;
      });

      print("✅ Loaded bookmarked posts: $posts");
    } catch (e) {
      print('⚠️ Error fetching bookmarks: $e');
    }
  }

  String _getCategoryName(int? catId) {
    final categories = [
      {'Catid': 1, 'Name': 'General'},
      {'Catid': 2, 'Name': 'Education'},
      {'Catid': 3, 'Name': 'Health & beauty'},
      {'Catid': 4, 'Name': 'Love & relationship'},
      {'Catid': 5, 'Name': 'Arts'},
      {'Catid': 6, 'Name': 'Hobby'},
      {'Catid': 7, 'Name': 'Market'},
    ];

    final category = categories.firstWhere(
      (cat) => cat['Catid'] == catId,
      orElse: () => {'Catid': 0, 'Name': 'Unknown'},
    );

    return category['Name'] as String;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Center(child: Text('Bookmark')),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(0),
          child: Divider(),
        ),
      ),
      body: posts.isEmpty
          ? const Center(child: Text('No bookmarks yet'))
          : ListView.builder(
              itemCount: posts.length,
              itemBuilder: (context, index) {
                final post = posts[index];
                return PostInfo(
                  postId: post['postId'],
                  pfImage: post['Pfimage'],
                  text: post['text'],
                  image: post['image'],
                  catId: post['catId'],
                  categoryName: post['categoryName'],
                  postUserId: post['postUserId'],
                  likeCount: post['likeCount'],
                  commentCount: post['commentCount'],
                  onDelete: () {
                    setState(() {
                      posts.removeAt(index);
                    });
                  },
                );
              },
            ),
    );
  }
}
