import 'dart:convert';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/home/postInfo.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

class StPost extends StatefulWidget {
  const StPost({super.key});

  @override
  State<StPost> createState() => _StPostState();
}

class _StPostState extends State<StPost> {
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
      // ดึง users
      Map<String, dynamic> usersMap = {};
      final userResponse = await http.get(Uri.parse('${ApiConfig.baseUrl}/users'));
      if (userResponse.statusCode == 200) {
        usersMap = json.decode(userResponse.body) as Map<String, dynamic>;
      }

      // ดึง posts
      final response = await http.get(Uri.parse('${ApiConfig.baseUrl}/posts'));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = json.decode(response.body);

        final loadedPosts = await Future.wait(
          data.entries.map((entry) async {
            final value = entry.value;

            // เฉพาะโพสต์ของ user นี้
            if (value['userID'].toString() != userId.toString()) {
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
              if (user['pfimage'] != null &&
                  user['pfimage'].toString().isNotEmpty) {
                pfImage = '${ApiConfig.baseUrl}/images/${user['pfimage']}';
              }
            }

            // like count
            int likeCount = 0;
            try {
              final likeRes = await http.get(
                Uri.parse('${ApiConfig.baseUrl}/likes/${value['postId']}'),
              );
              if (likeRes.statusCode == 200) {
                final likeData = json.decode(likeRes.body);
                likeCount = likeData['count'] ?? 0;
              }
            } catch (_) {}

            // comment count
            int commentCount = 0;
            try {
              final cmtRes = await http.get(
                Uri.parse('${ApiConfig.baseUrl}/comments/${value['postId']}'),
              );
              if (cmtRes.statusCode == 200) {
                final cmtData = json.decode(cmtRes.body);
                commentCount = cmtData['count'] ?? 0;
              }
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
          }).toList(),
        );

        setState(() {
          posts = loadedPosts.whereType<Map<String, dynamic>>().toList();
        });

        print("✅ Loaded posts for userId=$userId : $posts");
      }
    } catch (e) {
      print('Error fetching posts: $e');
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
        title: const Center(child: Text('Post')),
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
