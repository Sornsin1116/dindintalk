import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/home/fullpost.dart';

class Reportview extends StatefulWidget {
  const Reportview({super.key});

  @override
  State<Reportview> createState() => _ReportviewState();
}

class _ReportviewState extends State<Reportview> {
  List<Map<String, dynamic>> reports = [];

  String selectedCategory = 'All';
  List<String> categories = [
    'All',
    'Bullying',
    'Spam',
    'Suicide',
    'Violence',
    'Sexual acticvity',
  ];

  Set<String> selectedUserIds = {};

  // ✅ เพิ่ม category map แบบเดียวกับหน้า Home
  final categoryList = [
    {'Catid': 1, 'Name': 'General'},
    {'Catid': 2, 'Name': 'Education'},
    {'Catid': 3, 'Name': 'Health & beauty'},
    {'Catid': 4, 'Name': 'Love & relationship'},
    {'Catid': 5, 'Name': 'Arts'},
    {'Catid': 6, 'Name': 'Hobby'},
    {'Catid': 7, 'Name': 'Market'},
  ];

  // ✅ เก็บข้อมูล users
  Map<String, dynamic> usersMap = {};

  @override
  void initState() {
    super.initState();
    fetchUsersAndReports();
  }

  Future<void> fetchUsersAndReports() async {
    await fetchAllUsers();
    await fetchReports();
  }

  // ✅ ดึง users ทั้งหมด
  Future<void> fetchAllUsers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';
      final userResponse = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/users'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (userResponse.statusCode == 200) {
        usersMap = json.decode(userResponse.body) as Map<String, dynamic>;
        debugPrint("✅ Users fetched: ${usersMap.length}");
      } else {
        debugPrint("❌ Failed to fetch users: ${userResponse.statusCode}");
      }
    } catch (e) {
      debugPrint('Error fetching users: $e');
    }
  }

  Future<String> getUsername(String userId) async {
    if (usersMap.containsKey(userId)) {
      return usersMap[userId]['username'] ?? userId;
    }
    return userId;
  }

  Future<String> getPfImage(String userId) async {
    if (usersMap.containsKey(userId)) {
      final user = usersMap[userId];
      if (user['pfimage'] != null && user['pfimage'].toString().isNotEmpty) {
        return '${ApiConfig.baseUrl}/images/${user['pfimage']}';
      }
    }
    return '${ApiConfig.baseUrl}/images/default.jpg';
  }

  Future<void> fetchReports() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) return;

      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/reports'),
        headers: {'Authorization': 'Bearer $token'},
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final List<dynamic> fetchedReports = data['reports'] ?? [];
        final List<Map<String, dynamic>> mappedReports = [];

        for (final r in fetchedReports) {
          final reporterUsername = await getUsername(
            r['reportedBy'].toString(),
          );

          // ✅ ดึงข้อมูลโพสต์
          final postRes = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/posts/${r['postID']}'),
            headers: {'Authorization': 'Bearer $token'},
          );

          if (postRes.statusCode == 200) {
            final postData = jsonDecode(postRes.body);
            final userId = postData['userID'].toString();
            final postUsername = await getUsername(userId);
            final pfImage = await getPfImage(userId);

            // ✅ รูปโพสต์
            final fileName = postData['img']?.toString();
            final imageUrl = (fileName != null && fileName.isNotEmpty)
                ? "${ApiConfig.baseUrl}/images/$fileName"
                : null;

            // ✅ likeCount
            int likeCount = 0;
            try {
              final likeRes = await http.get(
                Uri.parse('${ApiConfig.baseUrl}/likes/${postData['postId']}'),
              );
              if (likeRes.statusCode == 200) {
                final likeData = jsonDecode(likeRes.body);
                likeCount = likeData['count'] ?? 0;
              }
            } catch (e) {
              debugPrint("Error fetching likes: $e");
            }

            // ✅ commentCount
            int commentCount = 0;
            try {
              final cmtRes = await http.get(
                Uri.parse(
                  '${ApiConfig.baseUrl}/comments/${postData['postId']}',
                ),
              );
              if (cmtRes.statusCode == 200) {
                final cmtData = jsonDecode(cmtRes.body);
                commentCount = cmtData['count'] ?? 0;
              }
            } catch (e) {
              debugPrint("Error fetching comments: $e");
            }

            // ✅ หา categoryName จาก catId
            final catId = postData['Catid'] ?? 0;
            final categoryName = categoryList.firstWhere(
              (cat) => cat['Catid'] == catId,
              orElse: () => {'Name': 'Unknown'},
            )['Name'];

            mappedReports.add({
              'reporter': reporterUsername,
              'type': r['reason'] ?? 'Unknown',
              'postID': r['postID'].toString(),
              'postOwner': postUsername,
              'pfImage': pfImage,
              'text': postData['text'] ?? '',
              'image': imageUrl,
              'catId': catId,
              'categoryName': categoryName,
              'likeCount': likeCount,
              'commentCount': commentCount,
              'postUserId': int.tryParse(userId) ?? 0,
            });
          }
        }

        setState(() {
          reports = mappedReports;
        });
      } else {
        debugPrint("❌ Failed to fetch reports: ${res.statusCode}");
      }
    } catch (e) {
      debugPrint('Error fetching reports: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredReports = selectedCategory == 'All'
        ? reports
        : reports.where((r) => r['type'] == selectedCategory).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                    },
                    child: const Icon(Icons.arrow_back),
                  ),
                  const Spacer(),
                  const Text(
                    'Report',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const Spacer(flex: 2),
                ],
              ),
            ),
            // Category filter
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final category in categories)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: GestureDetector(
                                onTap: () {
                                  setState(() {
                                    selectedCategory = category;
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selectedCategory == category
                                        ? Colors.amber[600]
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: selectedCategory == category
                                          ? Colors.amber
                                          : Colors.grey,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    category,
                                    style: TextStyle(
                                      color: selectedCategory == category
                                          ? Colors.white
                                          : Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.search),
                ],
              ),
            ),

            const SizedBox(height: 10),
            // ✅ List Reports
            Expanded(
              child: ListView.builder(
                itemCount: filteredReports.length,
                itemBuilder: (context, index) {
                  final report = filteredReports[index];
                  final reporter = report['reporter'];
                  final postOwner = report['postOwner'] ?? 'Loading...';
                  final postText = report['text'] ?? '';
                  final reason = report['type'] ?? 'Report';
                  final isSelected = selectedUserIds.contains(reporter);

                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ViewFullpost(
                            postId: int.parse(report['postID']),
                            pfImage: report['pfImage'],
                            text: postText,
                            image: report['image'],
                            catId: report['catId'],
                            categoryName: report['categoryName'],
                            likeCount: report['likeCount'],
                            commentCount: report['commentCount'],
                            postUserId: report['postUserId'],
                          ),
                        ),
                      );
                    },
                    child: Container(
                      color: isSelected ? Colors.white : Colors.blue[50],
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 16,
                      ),
                      margin: const EdgeInsets.only(bottom: 1),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundImage: NetworkImage(report['pfImage']),
                            backgroundColor: Colors.grey[200],
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$reporter',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$reason reason: $postText',
                                  style: const TextStyle(color: Colors.black87),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Report : $postOwner',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },  
              ),
            ),
          ],
        ),
      ),
    );
  }
}
