import 'dart:convert';
import 'package:dindintalk/feed/home/fullpost.dart';
import 'package:dindintalk/navbar.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dindintalk/event_detail_popup.dart';

class Noti extends StatefulWidget {
  const Noti({super.key});

  @override
  State<Noti> createState() => _NotiState();
}

class _NotiState extends State<Noti> with SingleTickerProviderStateMixin {
  int? currentUserId;
  List<Map<String, dynamic>> postNotifications = [];
  List<Map<String, dynamic>> eventNotifications = [];
  bool isLoading = true;
  

  late TabController _tabController;

  final categories = [
    {'Catid': 1, 'Name': 'General'},
    {'Catid': 2, 'Name': 'Education'},
    {'Catid': 3, 'Name': 'Health & beauty'},
    {'Catid': 4, 'Name': 'Love & relationship'},
    {'Catid': 5, 'Name': 'Arts'},
    {'Catid': 6, 'Name': 'Hobby'},
    {'Catid': 7, 'Name': 'Market'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadUserAndNotifications();
    
  }

  Future<void> loadUserAndNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    if (token != null) {
      final payload = json.decode(
        utf8.decode(base64Url.decode(base64Url.normalize(token.split(".")[1]))),
      );
      currentUserId = int.tryParse(payload['user_id'].toString());
      fetchNotifications();
    } else {
      setState(() => isLoading = false);
    }
  }

  Future<void> fetchNotifications() async {
    if (currentUserId == null) return;

    setState(() => isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token') ?? '';

      // โหลดสถานะอ่านของโพสต์จาก DB
      Map<String, dynamic> postReadMap = {};
      final postReadRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/postNotifications/$currentUserId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (postReadRes.statusCode == 200) {
        postReadMap = json.decode(postReadRes.body);
      }

      // โหลดสถานะอ่านของอีเวนต์จาก DB
      Map<String, dynamic> eventReadMap = {};
      final eventReadRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/eventNotifications/$currentUserId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (eventReadRes.statusCode == 200) {
        eventReadMap = json.decode(eventReadRes.body);
      }

      // --- Users ---
      Map<String, dynamic> usersMap = {};
      final userRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/users'));
      if (userRes.statusCode == 200) {
        usersMap = json.decode(userRes.body) as Map<String, dynamic>;
      }

      // --- Posts ---
      final postRes = await http.get(Uri.parse('${ApiConfig.baseUrl}/posts'));
      final allPosts = postRes.statusCode == 200
          ? (json.decode(postRes.body) as Map<String, dynamic>)
          : {};

      // --- Comments ---
      final commentRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/comments'),
      );
      final allComments = commentRes.statusCode == 200
          ? List<Map<String, dynamic>>.from(json.decode(commentRes.body))
          : [];

      // --- Post Notifications ---
      List<Map<String, dynamic>> myPostNotifications = [];
      for (var entry in allPosts.entries) {
        final p = entry.value;
        if (int.tryParse(p['userID'].toString()) != currentUserId) continue;

        final userId = p['userID'].toString();
        String pfImage = '${ApiConfig.baseUrl}/images/default.jpg';
        if (usersMap.containsKey(userId)) {
          final u = usersMap[userId];
          if (u['pfimage'] != null && u['pfimage'].toString().isNotEmpty) {
            pfImage = '${ApiConfig.baseUrl}/images/${u['pfimage']}';
          }
        }

        final latestComment = allComments
            .where(
              (c) =>
                  int.tryParse(c['postId'].toString()) ==
                  int.tryParse(p['postId'].toString()),
            )
            .fold<Map<String, dynamic>?>(null, (prev, c) {
              if (prev == null) return c;
              return DateTime.parse(
                    c['createdAt'],
                  ).isAfter(DateTime.parse(prev['createdAt']))
                  ? c
                  : prev;
            });

        int likeCount = 0;
        try {
          final likeRes = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/likes/${p['postId']}'),
          );
          if (likeRes.statusCode == 200) {
            likeCount = json.decode(likeRes.body)['count'] ?? 0;
          }
        } catch (_) {}

        int commentCount = 0;
        try {
          final cmtRes = await http.get(
            Uri.parse('${ApiConfig.baseUrl}/comments/${p['postId']}'),
          );
          if (cmtRes.statusCode == 200) {
            commentCount = json.decode(cmtRes.body)['count'] ?? 0;
          }
        } catch (_) {}

        final postIdStr = p['postId'].toString();
        final bool isRead = postReadMap.containsKey(postIdStr) &&
            postReadMap[postIdStr]['isRead'] == true;

        myPostNotifications.add({
          'title': p['text'],
          'subtitle': latestComment != null ? latestComment['text'] : '',
          'time': latestComment != null
              ? DateTime.parse(
                  latestComment['createdAt'],
                ).toIso8601String().substring(11, 16)
              : '',
          'postId': int.tryParse(p['postId'].toString()) ?? 0,
          'pfImage': pfImage,
          'image': p['img'],
          'catId': int.tryParse(p['Catid'].toString()) ?? 0,
          'categoryName': categories.firstWhere(
            (cat) => cat['Catid'] == int.tryParse(p['Catid'].toString()),
            orElse: () => {'Name': 'Unknown'},
          )['Name'],
          'likeCount': likeCount,
          'commentCount': commentCount,
          'postUserId': int.tryParse(p['userID'].toString()) ?? 0,
          'isRead': isRead, // ใช้จากฐานข้อมูลจริง
        });
      }

      // --- Events ---
      final eventRes = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/events'),
        headers: {'Authorization': 'Bearer $token'},
      );

      List<Map<String, dynamic>> fetchedEvents = [];
      if (eventRes.statusCode == 200) {
        final List events = json.decode(eventRes.body);
        for (var e in events) {
          String startDate = '';
          String endDate = '';
          try {
            startDate = e['startDate'] != null
                ? DateTime.parse(
                    e['startDate'],
                  ).toIso8601String().substring(0, 10)
                : '';
            endDate = e['endDate'] != null
                ? DateTime.parse(
                    e['endDate'],
                  ).toIso8601String().substring(0, 10)
                : '';
          } catch (_) {}

          final eventIdStr = e['eventId'].toString();
          final bool isRead = eventReadMap.containsKey(eventIdStr) &&
              eventReadMap[eventIdStr]['isRead'] == true;

          fetchedEvents.add({
            'eventData': e,
            'title': (e['title'] ?? '').replaceAll('\n', ' ').trim(),
            'subtitle': (e['description'] ?? '').replaceAll('\n', ' ').trim(),
            'time': '$startDate - $endDate',
            'isRead': isRead, // ใช้จากฐานข้อมูลจริง
          });
        }
      }

      setState(() {
        postNotifications = myPostNotifications;
        eventNotifications = fetchedEvents;
        isLoading = false;
      });
    } catch (e) {
      setState(() => isLoading = false);
      debugPrint('❌ Error fetching notifications: $e');
    }
  }

  // --- Mark Post as Read ---
  Future<void> markPostAsReadAndOpen(int index) async {
    final item = postNotifications[index];
    setState(() => postNotifications[index]['isRead'] = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token != null) {
        final url = Uri.parse(
          '${ApiConfig.baseUrl}/posts/${item['postId']}/mark-read',
        );
        final res = await http.post(
          url,
          headers: {'Authorization': 'Bearer $token'},
        );
        if (res.statusCode != 200) {
          debugPrint("❌ Mark-read failed: ${res.body}");
        }
      }
    } catch (e) {
      debugPrint("❌ Error updating read status: $e");
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewFullpost(
          postId: item['postId'] as int,
          pfImage: item['pfImage'] ?? '${ApiConfig.baseUrl}/images/default.jpg',
          text: item['title'] ?? '',
          image: item['image'] != null && item['image'].toString().isNotEmpty
              ? '${ApiConfig.baseUrl}/images/${item['image']}'
              : null,
          catId: item['catId'] as int,
          categoryName: item['categoryName'] ?? 'Unknown',
          likeCount: item['likeCount'] ?? 0,
          commentCount: item['commentCount'] ?? 0,
          postUserId: item['postUserId'] as int,
        ),
      ),
    );
  }

  // --- Mark Event as Read & Open ---
  Future<void> openEventInEventTab(Map<String, dynamic> item) async {
  final eventData = EventModel(
    eventId: item['eventData']['eventId'],
    title: item['eventData']['title'] ?? '',
    description: item['eventData']['description'] ?? '',
    location: item['eventData']['location'] ?? '',
    startDate: DateTime.parse(item['eventData']['startDate']),
    endDate: DateTime.parse(item['eventData']['endDate']),
    eventImage: item['eventData']['eventImage'] ?? '',
  );

  // 1️⃣ Update local state
  setState(() {
    eventNotifications[eventNotifications.indexOf(item)]['isRead'] = true;
  });

  // 2️⃣ Save eventId ลง SharedPreferences
  final prefs = await SharedPreferences.getInstance();
  List<String> readEventIds = prefs.getStringList('readEventIds') ?? [];
  if (!readEventIds.contains(eventData.eventId.toString())) {
    readEventIds.add(eventData.eventId.toString());
    await prefs.setStringList('readEventIds', readEventIds);
  }

  // 3️⃣ เรียก API mark-read
  try {
    final token = prefs.getString('token');
    if (token != null) {
      final url = Uri.parse(
        '${ApiConfig.baseUrl}/events/${item['eventData']['eventId']}/mark-read',
      );
      final res = await http.post(
        url,
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) {
        debugPrint("❌ Event mark-read failed: ${res.body}");
      }
    }
  } catch (e) {
    debugPrint("❌ Error updating event read status: $e");
  }

  // 4️⃣ Show popup
  await showEventDetailPopup(context, eventData);

  // 5️⃣ Navigate
  Navigator.pushReplacement(
    context,
    MaterialPageRoute(
      builder: (_) => Navbar(
        userId: currentUserId!,
        userRole: 1,
        initialTabIndex: 1,
        initialEvent: eventData,
      ),
    ),
  );
}

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Container(
                    color: Colors.white,
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: Colors.blue,
                      labelColor: Colors.black,
                      unselectedLabelColor: Colors.grey,
                      tabs: const [
                        Tab(text: "Post"),
                        Tab(text: "Event"),
                      ],
                    ),
                  ),
                  Expanded(
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        ListView.builder(
                          itemCount: postNotifications.length,
                          itemBuilder: (context, index) {
                            final item = postNotifications[index];
                            final isRead = item['isRead'] as bool;

                            return InkWell(
                              onTap: () => markPostAsReadAndOpen(index),
                              child: Container(
                                color: isRead
                                    ? Colors.white
                                    : Colors.blue.shade50,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.chat_bubble_outline,
                                  ),
                                  title: Text(
                                    item['title'] ?? '',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  subtitle: item['subtitle'] != ''
                                      ? Text(item['subtitle'] ?? '')
                                      : null,
                                  trailing: Text(item['time'] ?? ''),
                                ),
                              ),
                            );
                          },
                        ),
                        ListView.builder(
                          itemCount: eventNotifications.length,
                          itemBuilder: (context, index) {
                            final item = eventNotifications[index];
                            final isRead = item['isRead'] as bool;

                            return InkWell(
                              onTap: () => openEventInEventTab(item),
                              child: Container(
                                color: isRead
                                    ? Colors.white
                                    : Colors.blue.shade50,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 8,
                                ),
                                child: ListTile(
                                  leading: const Icon(Icons.event_note),
                                  title: Text(item['title'] ?? ''),
                                  subtitle: Text(item['subtitle'] ?? ''),
                                  trailing: Text(item['time'] ?? ''),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
