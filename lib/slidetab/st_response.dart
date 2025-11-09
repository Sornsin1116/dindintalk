import 'dart:convert';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/home/postInfo.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class StResponse extends StatefulWidget {
  const StResponse({super.key});

  @override
  State<StResponse> createState() => _StResponseState();
}

class _StResponseState extends State<StResponse> {
  List<Map<String, dynamic>> posts = [];
  String? token;
  int? userId;

  @override
  void initState() {
    super.initState();
    loadTokenAndFetchPosts();
  }

  Future<void> loadTokenAndFetchPosts() async {
    final prefs = await SharedPreferences.getInstance();
    final storedToken = prefs.getString('token');

    if (storedToken == null || storedToken.isEmpty) {
      print('⚠️ Token is null or empty');
      return;
    }

    token = storedToken;

    try {
      // Decode JWT payload
      final parts = token!.split('.');
      if (parts.length != 3) {
        print('⚠️ Invalid token format');
        return;
      }

      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final payloadMap =
          json.decode(utf8.decode(base64Url.decode(normalized)));

      if (payloadMap['user_id'] == null) {
        print('⚠️ user_id is missing in token');
        return;
      }

      userId = int.tryParse(payloadMap['user_id'].toString());
      print('✅ Decoded userId: $userId');

      await fetchPostsForUser();
    } catch (e) {
      print('⚠️ Error decoding token: $e');
    }
  }

  Future<void> fetchPostsForUser() async {
    if (userId == null) return;

    try {
      // 1. ดึง users
      Map<String, dynamic> usersMap = {};
      final userResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/users'));
      if (userResponse.statusCode == 200) {
        usersMap = json.decode(userResponse.body) as Map<String, dynamic>;
      }

      // 2. ดึง posts
      final postsResp = await http.get(Uri.parse('${ApiConfig.baseUrl}/posts'));
      if (postsResp.statusCode != 200) {
        print("❌ Failed to load posts: ${postsResp.statusCode}");
        return;
      }
      final Map<String, dynamic> postsData = json.decode(postsResp.body);

      // 3. ดึง comments ทั้งหมด
      final commentsResp = await http.get(Uri.parse('${ApiConfig.baseUrl}/comments'));
      if (commentsResp.statusCode != 200) {
        print("❌ Failed to load comments: ${commentsResp.statusCode}");
        return;
      }
      final List<dynamic> commentsData = json.decode(commentsResp.body);

      // 4. กรองเฉพาะ comment ของ user
      final userComments = commentsData
          .where((c) => c['userID'].toString() == userId.toString())
          .toList();

      // 5. เลือกเฉพาะ post ที่ user เคย comment
      final filteredPosts = postsData.entries
          .map((entry) {
            final value = entry.value;
            if (!userComments.any((c) => c['postId'] == value['postId'])) {
              return null;
            }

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

            // like count
            int likeCount = 0;
            try {
              // อาจเรียก API likes ถ้ามี
            } catch (_) {}

            // comment count
            int commentCount = 0;
            try {
              final cmtData = commentsData.where((c) => c['postId'] == value['postId']).toList();
              commentCount = cmtData.length;
            } catch (_) {}

            return {
              "postId": value['postId'],
              "Pfimage": pfImage,
              "text": value['text'],
              "image": imageUrl,
              "catId": value['Catid'],
              "categoryName": _getCategoryName(value['Catid']),
              "userRole": 1,
              "userId": int.tryParse(uid) ?? 0,
              "likeCount": likeCount,
              "commentCount": commentCount,
            };
          })
          .whereType<Map<String, dynamic>>()
          .toList();

      setState(() {
        posts = filteredPosts;
      });

      print("✅ Loaded posts with user comments: $posts");
    } catch (e) {
      print('⚠️ Error fetching posts: $e');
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
        title: const Center(child: Text('Response')),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(0),
          child: Divider(),
        ),
      ),
      body: posts.isEmpty
          ? const Center(child: CircularProgressIndicator())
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
                  postUserId: post['userId'],
                  likeCount: post['likeCount'],
                  commentCount: post['commentCount'],
                );
              },
            ),
    );
  }
}
