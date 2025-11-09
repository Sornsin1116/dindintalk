import 'dart:convert';
import 'package:dindintalk/addpost.dart';
import 'package:dindintalk/feed/home/categories.dart';
import 'package:dindintalk/feed/home/postInfo.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dindintalk/api_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool isSearchClicked = false;
  final TextEditingController _searchController = TextEditingController();
  final int userRole = 1;

  final categories = [
    {'Catid': 1, 'Name': 'General'},
    {'Catid': 2, 'Name': 'Education'},
    {'Catid': 3, 'Name': 'Health & beauty'},
    {'Catid': 4, 'Name': 'Love & relationship'},
    {'Catid': 5, 'Name': 'Arts'},
    {'Catid': 6, 'Name': 'Hobby'},
    {'Catid': 7, 'Name': 'Market'},
  ];

  List<Map<String, dynamic>> posts = [];
  bool isLoading = true;
  int? selectedCatId;

  @override
  void initState() {
    super.initState();
    fetchUsersAndPosts();
  }

  Future<void> fetchUsersAndPosts() async {
  setState(() {
    isLoading = true;
  });

  // ✅ โหลด token จาก SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  final token = prefs.getString('token');

  // ✅ ดึง users จาก API
  Map<String, dynamic> usersMap = {};
  try {
    final userResponse = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/users'),
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );
    if (userResponse.statusCode == 200) {
      usersMap = json.decode(userResponse.body) as Map<String, dynamic>;
      debugPrint("Users fetched: ${usersMap.length}");
    }
  } catch (e) {
    debugPrint('Error fetching users: $e');
  }

  // ✅ ดึง posts จาก API
  try {
    final url = Uri.parse("${ApiConfig.baseUrl}/posts");
    final response = await http.get(
      url,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);

      final loadedPosts = await Future.wait(
        data.entries.map((entry) async {
          final value = entry.value;

          // ✅ รูปโพสต์
          final fileName = value['img']?.toString();
          final imageUrl = (fileName != null && fileName.isNotEmpty)
              ? "${ApiConfig.baseUrl}/images/$fileName"
              : null;

          // ✅ รูปโปรไฟล์ผู้โพสต์
          final userId = value['userID'].toString();
          String pfImage = '${ApiConfig.baseUrl}/images/default.jpg';
          if (usersMap.containsKey(userId)) {
            final user = usersMap[userId];
            if (user['pfimage'] != null && user['pfimage'].toString().isNotEmpty) {
              pfImage = '${ApiConfig.baseUrl}/images/${user['pfimage']}';
            }
          }

          // ✅ ดึงจำนวน like พร้อมส่ง token
          int likeCount = 0;
          bool userLiked = false;
          try {
            final postIdValue = value['postId'];
            final postIdStr = postIdValue?.toString() ?? '';
            final uri = Uri.parse('${ApiConfig.baseUrl}/likes/$postIdStr');

            debugPrint('📡 Fetching likes for postId: $postIdStr -> $uri');

            final likeRes = await http.get(uri, headers: {
              "Authorization": "Bearer $token",
              "Content-Type": "application/json",
            });

            debugPrint('   → likes status: ${likeRes.statusCode}');
            debugPrint('   → likes body: ${likeRes.body}');

            if (likeRes.statusCode == 200) {
              final likeDataRaw = json.decode(likeRes.body);
              if (likeDataRaw is Map && likeDataRaw.containsKey('likeCount')) {
                likeCount = likeDataRaw['likeCount'] ?? 0;
                userLiked = likeDataRaw['userLiked'] ?? false;
              }
              debugPrint('   → resolved likeCount: $likeCount , userLiked: $userLiked');
            } else {
              debugPrint('   → Failed to fetch likes (status != 200)');
            }
          } catch (e, st) {
            debugPrint('Error fetching likes: $e\n$st');
          }

          // ✅ ดึงจำนวน comment พร้อม token
          int commentCount = 0;
          try {
            final cmtRes = await http.get(
              Uri.parse('${ApiConfig.baseUrl}/comments/${value['postId']}'),
              headers: {
                "Authorization": "Bearer $token",
                "Content-Type": "application/json",
              },
            );
            if (cmtRes.statusCode == 200) {
              final cmtData = json.decode(cmtRes.body);
              commentCount = cmtData['count'] ?? 0;
            }
          } catch (e) {
            debugPrint("Error fetching comments: $e");
          }

          return {
            "postId": value['postId'],
            "Pfimage": pfImage,
            "text": value['text'],
            "image": imageUrl,
            "Catid": value['Catid'],
            "Name": categories.firstWhere(
              (cat) => cat['Catid'] == value['Catid'],
              orElse: () => {'Name': 'Unknown'},
            )['Name'],
            "UserId": int.tryParse(userId) ?? 0,
            "likeCount": likeCount,
            "commentCount": commentCount,
          };
        }).toList(),
      );

      setState(() {
        posts = loadedPosts;
        isLoading = false;
      });
    } else {
      throw Exception('Failed to load posts');
    }
  } catch (e) {
    debugPrint('Error fetching posts: $e');
    setState(() {
      isLoading = false;
    });
  }
}


  @override
  Widget build(BuildContext context) {
    final filteredPosts = selectedCatId == null
        ? posts
        : posts.where((post) => post['Catid'] == selectedCatId).toList();

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Expanded(
              child: isSearchClicked
                  ? Container(
                      height: 20,
                      child: TextField(
                        controller: _searchController,
                        onChanged: (context) {},
                        decoration: const InputDecoration(
                          hintStyle: TextStyle(color: Colors.grey),
                          border: InputBorder.none,
                          hintText: "Search. . .",
                        ),
                      ),
                    )
                  : SafeArea(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 30,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: categories.length,
                              itemBuilder: (context, index) {
                                final datacat = categories[index];
                                final catId = datacat['Catid'] as int;
                                final isSelected = selectedCatId == catId;

                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8.0,
                                  ),
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        if (selectedCatId == catId) {
                                          selectedCatId = null;
                                        } else {
                                          selectedCatId = catId;
                                        }
                                      });
                                    },
                                    child: Categories(
                                      catId: catId,
                                      categoryName: datacat['Name'] as String,
                                      isSelected: isSelected,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            IconButton(
              icon: Icon(isSearchClicked ? Icons.close : Icons.search),
              color: Colors.black,
              onPressed: () {
                setState(() {
                  isSearchClicked = !isSearchClicked;
                  if (!isSearchClicked) _searchController.clear();
                });
              },
            ),
          ],
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(0),
          child: Divider(height: 1),
        ),
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Container(
                color: Colors.white,
                child: Column(
                  children: [
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredPosts.length,
                      itemBuilder: (context, index) {
                        final data = filteredPosts[index];
                        return PostInfo(
                          postId: data['postId'] as int,
                          pfImage: data['Pfimage'] as String,
                          text: data['text'] as String,
                          image: data['image'] as String?,
                          catId: data['Catid'] as int,
                          categoryName: data['Name'] as String,
                          postUserId: data['UserId'] as int,
                          likeCount: data["likeCount"] ?? 0,
                          commentCount: data["commentCount"] ?? 0,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            PageRouteBuilder(
              transitionDuration: const Duration(milliseconds: 100),
              reverseTransitionDuration: const Duration(milliseconds: 100),
              pageBuilder: (context, animation, secondaryAnimation) =>
                  const Addpost(),
              transitionsBuilder:
                  (context, animation, secondaryAnimation, child) {
                    const begin = Offset(0.0, 1.0);
                    const end = Offset.zero;
                    final tween = Tween(begin: begin, end: end);
                    return SlideTransition(
                      position: animation.drive(tween),
                      child: child,
                    );
                  },
            ),
          );
        },
        backgroundColor: Colors.amber[600],
        shape: const CircleBorder(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
