import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dindintalk/api_config.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // สำหรับจัดการวันเวลา

class Chatscreen extends StatefulWidget {
  final String userId;
  final String userName;
  const Chatscreen({super.key, required this.userId, required this.userName});

  @override
  State<Chatscreen> createState() => _ChatscreenState();
}

class _ChatscreenState extends State<Chatscreen> {
  List<Map<String, dynamic>> messages = [];
  Map<String, List<Map<String, dynamic>>> groupedMessages = {}; // แบ่งกลุ่มตามวัน
  List<String> groupKeys = []; // ลำดับวัน
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  String? token;
  String? myUserId;

  // map เก็บ userId → avatar URL
  Map<String, String> userAvatars = {};

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString("token");
    myUserId = prefs.getInt("user_id")?.toString();
    fetchMessages();
  }

  // ฟังก์ชันดึงข้อมูลผู้ใช้
  Future<void> fetchUserAvatar(String userId) async {
    if (userAvatars.containsKey(userId)) return; // โหลดแล้ว
    final url = Uri.parse('${ApiConfig.baseUrl}/users/$userId');
    try {
      final resp = await http.get(url, headers: {'Authorization': 'Bearer $token'});
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        String avatar = '${ApiConfig.baseUrl}/images/default.jpg';
        if (data['pfimage'] != null && data['pfimage'].toString().isNotEmpty) {
          avatar = '${ApiConfig.baseUrl}/images/${data['pfimage']}';
        }
        userAvatars[userId] = avatar;
      } else {
        userAvatars[userId] = '${ApiConfig.baseUrl}/images/default.jpg';
      }
    } catch (e) {
      print("❌ fetchUserAvatar error: $e");
      userAvatars[userId] = '${ApiConfig.baseUrl}/images/default.jpg';
    }
  }

  Future<void> fetchMessages() async {
    if (token == null || myUserId == null) return;

    final url = Uri.parse('${ApiConfig.baseUrl}/chat/messages');
    try {
      final resp = await http.get(url, headers: {'Authorization': 'Bearer $token'});
      if (resp.statusCode == 200) {
        final data = json.decode(resp.body);
        if (data is! List) return;

        List<Map<String, dynamic>> loaded = [];
        for (var chat in data) {
          final messagesList = chat['messages'] as List<dynamic>? ?? [];
          for (var msg in messagesList) {
            String senderId = msg['senderId']?.toString() ?? '';
            String receiverId = msg['receiverId']?.toString() ?? '';

            if ((senderId == myUserId && receiverId == widget.userId) ||
                (senderId == widget.userId && receiverId == myUserId)) {
              DateTime msgTime = DateTime.tryParse(msg['timestamp'] ?? '') ?? DateTime.now();
              String displayTime = formatMessageTime(msgTime);

              // โหลด avatar ของ sender
              await fetchUserAvatar(senderId);

              loaded.add({
                'text': msg['message']?.toString() ?? '',
                'isMe': senderId == myUserId,
                'time': displayTime,
                'date': msgTime,
                'userId': senderId,
                'userName': senderId == myUserId
                    ? widget.userName
                    : chat['name']?.toString() ?? 'User $senderId',
                'avatar': userAvatars[senderId] ?? '${ApiConfig.baseUrl}/images/default.jpg',
              });
            }
          }
        }

        loaded.sort((a, b) => (a['date'] as DateTime).compareTo(a['date'] as DateTime));

        groupedMessages.clear();
        for (var msg in loaded) {
          String key = getDateKey(msg['date']);
          if (!groupedMessages.containsKey(key)) groupedMessages[key] = [];
          groupedMessages[key]!.add(msg);
        }
        groupKeys = groupedMessages.keys.toList();

        setState(() => messages = loaded);

        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
          }
        });
      }
    } catch (e) {
      print("❌ fetchMessages error: $e");
    }
  }

  String formatMessageTime(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDate = DateTime(time.year, time.month, time.day);

    if (msgDate == today) {
      return DateFormat.Hm().format(time);
    } else if (msgDate == yesterday) {
      return 'Yesterday ${DateFormat.Hm().format(time)}';
    } else {
      return DateFormat('d/M/yyyy HH:mm').format(time);
    }
  }

  String getDateKey(DateTime time) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final msgDate = DateTime(time.year, time.month, time.day);

    if (msgDate == today) return 'Today';
    if (msgDate == yesterday) return 'Yesterday';
    return DateFormat('d/M/yyyy').format(time);
  }

  Future<void> _sendMessage() async {
    if (token == null || myUserId == null) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final url = Uri.parse('${ApiConfig.baseUrl}/sendMessage');
    try {
      final resp = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({
          'receiverId': widget.userId,
          'message': text,
        }),
      );

      if (resp.statusCode == 200) {
        DateTime now = DateTime.now();
        String displayTime = formatMessageTime(now);
        String key = getDateKey(now);

        Map<String, dynamic> newMsg = {
          'text': text,
          'isMe': true,
          'time': displayTime,
          'date': now,
          'userId': myUserId ?? '',
          'userName': widget.userName,
          'avatar': userAvatars[myUserId ?? ''] ?? '${ApiConfig.baseUrl}/images/default.jpg',
        };

        setState(() {
          messages.add(newMsg);
          if (!groupedMessages.containsKey(key)) groupedMessages[key] = [];
          groupedMessages[key]!.add(newMsg);
          if (!groupKeys.contains(key)) groupKeys.add(key);
          _controller.clear();
        });

        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent + 60,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
            );
          }
        });
      }
    } catch (e) {
      print("❌ sendMessage error: $e");
    }
  }

  Widget _buildMessage(Map<String, dynamic> msg) {
    bool isMe = msg['isMe'] ?? false;
    String avatarUrl = msg['avatar'] ?? '${ApiConfig.baseUrl}/images/default.jpg';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Column(
        crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe)
                CircleAvatar(
                  radius: 14,
                  backgroundImage: NetworkImage(avatarUrl),
                  backgroundColor: Colors.grey[300],
                ),
              if (!isMe) const SizedBox(width: 6),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: isMe ? Colors.grey[200] : Colors.grey[300],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(msg['text'] ?? ''),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            child: Text(
              msg['time'] ?? '',
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateHeader(String date) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(date, style: const TextStyle(fontSize: 12, color: Colors.black87)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> items = [];
    for (var key in groupKeys) {
      items.add(_buildDateHeader(key));
      for (var msg in groupedMessages[key]!) {
        items.add(_buildMessage(msg));
      }
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.userName, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF2E3B4E),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              controller: _scrollController,
              children: items,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            color: const Color(0xFF384959),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: TextField(
                      controller: _controller,
                      decoration: const InputDecoration(hintText: 'Aa', border: InputBorder.none),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.white),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
