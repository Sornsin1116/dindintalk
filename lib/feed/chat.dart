import 'package:dindintalk/feed/chatscreen.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dindintalk/api_config.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class Chat extends StatefulWidget {
  const Chat({super.key});

  @override
  State<Chat> createState() => _ChatState();
}

class _ChatState extends State<Chat> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  List<ChatMessage> messages = [];
  List<ChatRequest> requests = [];

  String? _token;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadTokenAndFetchData();
  }

  Future<void> loadTokenAndFetchData() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString("token");
    if (token != null) {
      setState(() {
        _token = token;
      });
      await fetchMessages();
      await fetchRequests();
    } else {
      print("❌ No token found. Please login first.");
    }
  }

  /// Fetch user info จาก database ตาม userId
  Future<Map<String, String>> fetchUserInfo(String userId) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/users/$userId');
    try {
      final resp = await http.get(
        url,
        headers: {"Authorization": "Bearer $_token"},
      );
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        String pfImage = '${ApiConfig.baseUrl}/images/default.jpg';
        if (data['pfimage'] != null && data['pfimage'].toString().isNotEmpty) {
          pfImage = '${ApiConfig.baseUrl}/images/${data['pfimage']}';
        }
        return {
          'displayname': data['displayname'] ?? userId,
          'avatar': pfImage,
        };
      } else {
        return {'displayname': userId, 'avatar': '${ApiConfig.baseUrl}/images/default.jpg'};
      }
    } catch (e) {
      print("❌ fetchUserInfo error: $e");
      return {'displayname': userId, 'avatar': '${ApiConfig.baseUrl}/images/default.jpg'};
    }
  }

  Future<void> fetchMessages() async {
    if (_token == null) return;

    final url = Uri.parse('${ApiConfig.baseUrl}/chat/messages');
    try {
      final resp = await http.get(
        url,
        headers: {"Authorization": "Bearer $_token"},
      );
      print("fetchMessages status: ${resp.statusCode}");
      print("fetchMessages response body: ${resp.body}");

      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        List<ChatMessage> loadedMessages = [];

        if (data is List) {
          for (var item in data) {
            String otherUserId = item['userId'].toString();
            final userInfo = await fetchUserInfo(otherUserId);

            // ดึง messages ทั้งหมดของคู่สนทนานี้
            List<dynamic> allMessages = item['messages'] ?? [];
            String latestMessage = '';
            String time = 'now';
            if (allMessages.isNotEmpty) {
              allMessages.sort((a, b) {
                DateTime ta = DateTime.tryParse(a['timestamp']?.toString() ?? '') ?? DateTime.now();
                DateTime tb = DateTime.tryParse(b['timestamp']?.toString() ?? '') ?? DateTime.now();
                return ta.compareTo(tb);
              });
              final last = allMessages.last;
              latestMessage = last['message']?.toString() ?? '';
              time = last['timestamp']?.toString().substring(11, 16) ?? 'now';
            }

            loadedMessages.add(ChatMessage(
              userId: otherUserId,
              name: userInfo['displayname'] ?? 'User $otherUserId',
              avatarPath: userInfo['avatar'] ?? '${ApiConfig.baseUrl}/images/default.jpg',
              lastMessage: latestMessage,
              time: time,
              isRead: item['isRead'] ?? true,
            ));
          }
        }

        setState(() {
          messages = loadedMessages;
        });
        print("✅ Messages fetched: ${messages.length}");
      } else {
        print("❌ fetchMessages failed with status: ${resp.statusCode}");
      }
    } catch (e) {
      print("❌ fetchMessages error: $e");
    }
  }

  // ดึง request ที่ส่งมาหา user ปัจจุบัน
  Future<void> fetchRequests() async {
    final url = Uri.parse('${ApiConfig.baseUrl}/chat/requests');
    try {
      final resp = await http.get(
        url,
        headers: {"Authorization": "Bearer $_token"},
      );
      print("fetchRequests status: ${resp.statusCode}");
      print("fetchRequests response body: ${resp.body}");

      if (resp.statusCode == 200) {
        final decoded = json.decode(resp.body);
        List<dynamic> dataList;

        if (decoded is List) {
          dataList = decoded;
        } else if (decoded is Map && decoded.containsKey('requests')) {
          dataList = decoded['requests'];
        } else {
          dataList = [];
        }

        List<ChatRequest> loadedRequests = [];
        for (var item in dataList) {
          final userId = item['senderId'].toString();
          final userInfo = await fetchUserInfo(userId);
          loadedRequests.add(ChatRequest(
            userId: userId,
            avatarPath: userInfo['avatar']!,
            name: userInfo['displayname']!,
            message: item['message'] ?? 'Hi, want to chat?',
            time: item['time'] ?? 'now',
          ));
        }

        setState(() {
          requests = loadedRequests;
        });
        print("✅ Requests fetched: ${requests.length}");
      } else {
        print("❌ fetchRequests failed with status: ${resp.statusCode}");
      }
    } catch (e) {
      print("❌ fetchRequests error: $e");
    }
  }

  Future<void> onAccept(int index) async {
    final senderId = requests[index].userId;
    final url = Uri.parse('${ApiConfig.baseUrl}/chat/accept');

    final resp = await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $_token"
      },
      body: json.encode({'senderId': senderId}),
    );

    if (resp.statusCode == 200) {
      final data = json.decode(resp.body);
      final chatId = data['chatId'] ?? '';

      setState(() {
        requests[index].isAccepted = true;

        // เพิ่ม user เข้า messages แต่ยังไม่มีข้อความ
        messages.add(ChatMessage(
          userId: senderId,
          avatarPath: requests[index].avatarPath,
          name: requests[index].name,
          lastMessage: '', // ไม่มีข้อความ
          time: '',        // เวลาว่าง
          isRead: true,
        ));

        // ลบ request ออกจาก list
        requests.removeAt(index);
      });
    } else {
      print("❌ Accept request failed: ${resp.statusCode}");
    }
  }

  // กด Reject → ลบ request
  Future<void> onReject(int index) async {
    final senderId = requests[index].userId;
    final url = Uri.parse('${ApiConfig.baseUrl}/chat/reject');
    await http.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $_token"
      },
      body: json.encode({'senderId': senderId}),
    );

    setState(() {
      requests.removeAt(index);
    });
  }

  Widget buildMessageTile(ChatMessage msg) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: () {
          setState(() {
            msg.isRead = true;
          });
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Chatscreen(
                userId: msg.userId,
                userName: msg.name,
              ),
            ),
          );
        },
        child: Container(
          color: msg.isRead ? Colors.white : Colors.blue[100],
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(10.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      backgroundImage: NetworkImage(msg.avatarPath),
                      radius: 30,
                    ),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(msg.name,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text(msg.lastMessage),
                      ],
                    ),
                    const Spacer(),
                    Text(msg.time),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildRequestTile(ChatRequest req, int index) {
    return InkWell(
      onTap: () {
        if (req.isAccepted == true) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => Chatscreen(
                userId: req.userId,
                userName: req.name,
              ),
            ),
          );
        }
      },
      child: Container(
        color: req.isAccepted == true ? Colors.blue[100] : null,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (req.isAccepted == null)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ElevatedButton(
                          onPressed: () => onAccept(index),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: const Text('ACCEPT'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => onReject(index),
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                const Color.fromARGB(255, 151, 180, 255),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          child: const Text('REJECT'),
                        ),
                      ],
                    ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        backgroundImage: NetworkImage(req.avatarPath),
                        radius: 30,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            Text(req.message),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(req.time),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(height: 1, thickness: 1, color: Colors.grey),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          TabBar(
            controller: _tabController,
            tabs: const [Tab(text: 'Message'), Tab(text: 'Request')],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                ListView.builder(
                  itemCount: messages.length,
                  itemBuilder: (context, index) =>
                      buildMessageTile(messages[index]),
                ),
                ListView.builder(
                  itemCount: requests.length,
                  itemBuilder: (context, index) =>
                      buildRequestTile(requests[index], index),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String userId;
  final String avatarPath;
  final String name;
  final String lastMessage;
  final String time;
  bool isRead;

  ChatMessage({
    required this.userId,
    required this.avatarPath,
    required this.name,
    required this.lastMessage,
    required this.time,
    this.isRead = true,
  });
}

class ChatRequest {
  final String userId;
  final String avatarPath;
  final String name;
  final String message;
  final String time;
  bool? isAccepted;

  ChatRequest({
    required this.userId,
    required this.avatarPath,
    required this.name,
    required this.message,
    required this.time,
    this.isAccepted,
  });
}
