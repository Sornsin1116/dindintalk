import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/chat.dart';
import 'package:dindintalk/feed/event.dart';
import 'package:dindintalk/feed/home/home.dart';
import 'package:dindintalk/feed/noti.dart';
import 'package:dindintalk/login.dart';
import 'package:dindintalk/slidetab/setting.dart';
import 'package:dindintalk/slidetab/st_bookmark.dart';
import 'package:dindintalk/slidetab/st_post.dart';
import 'package:dindintalk/slidetab/st_response.dart';

class Navbar extends StatefulWidget {
  final int userId;
  final int userRole;
  final EventModel? initialEvent;
  final int initialTabIndex; // <-- เพิ่ม
  final bool openedFromNotification;
  const Navbar({
    super.key,
    required this.userId,
    required this.userRole,
    this.initialEvent,
    this.initialTabIndex = 0, // default Home
    this.openedFromNotification = false,
  });

  @override
  State<Navbar> createState() => _NavbarState();
}


class _NavbarState extends State<Navbar> {
  bool light1 = true;

  final ValueNotifier<String?> _displayName = ValueNotifier(null);
  final ValueNotifier<String?> _pfImage = ValueNotifier(null);
  final ValueNotifier<String?> _username = ValueNotifier(null);
  int? role;

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchUserData();

    // Poll API ทุก 5 วินาที
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      _fetchUserData();
    });
  }

  @override
  void didUpdateWidget(covariant Navbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) {
      _fetchUserData();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchUserData() async {
    try {
      final response = await http.get(Uri.parse("${ApiConfig.baseUrl}/users"));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final userData = data[widget.userId.toString()];

        if (userData != null) {
          if (_displayName.value != userData['displayname']) {
            _displayName.value = userData['displayname'];
          }
          if (_pfImage.value != userData['pfimage']?.trim()) {
            _pfImage.value = userData['pfimage']?.trim();
          }
          if (_username.value != userData['username']) {
            _username.value = userData['username'];
          }
          role = userData['role'];
        } else {
          print("⚠️ User with ID ${widget.userId} not found.");
        }
      } else {
        print("⚠️ Failed to fetch user data. Status: ${response.statusCode}");
      }
    } catch (e) {
      print("❌ Error fetching user data: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
       initialIndex: widget.initialTabIndex,
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Center(
            child: Image.asset('assets/images/dindin.png', width: 40),
          ),
          backgroundColor: Colors.white,
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(0),
            child: Divider(height: 2),
          ),
        ),
        drawer: Drawer(
          child: ValueListenableBuilder3<String?, String?, String?>(
            first: _displayName,
            second: _pfImage,
            third: _username,
            builder: (context, displayName, pfImage, username, _) {
              return Column(
                children: [
                  DrawerHeader(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          backgroundImage: pfImage != null && pfImage.isNotEmpty
                              ? NetworkImage(
                                  "${ApiConfig.baseUrl}/images/$pfImage",
                                )
                              : const AssetImage("assets/images/default.jpg")
                                    as ImageProvider,
                          radius: 33,
                        ),
                        const SizedBox(width: 15),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              displayName ?? 'username',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              username ?? 'username',
                              style: const TextStyle(
                                fontSize: 14,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 25),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _drawerButton(Icons.person, 'Post', const StPost()),
                          _drawerButton(
                            Icons.replay_outlined,
                            'Response',
                            const StResponse(),
                          ),
                          _drawerButton(
                            Icons.bookmark,
                            'Bookmark',
                            const StBookmark(),
                          ),
                          _drawerButton(
                            Icons.settings,
                            'Setting',
                            const Setting(),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.light_mode,
                                  color: light1 ? Colors.grey : Colors.amber,
                                ),
                                Switch(
                                  value: light1,
                                  onChanged: (bool value) {
                                    setState(() {
                                      light1 = value;
                                    });
                                  },
                                ),
                                Icon(
                                  Icons.dark_mode,
                                  color: light1
                                      ? Colors.deepPurpleAccent[800]
                                      : Colors.grey,
                                ),
                              ],
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const Login(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.logout_outlined,
                              color: Colors.red,
                            ),
                            label: const Text(
                              'Logout',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        body: TabBarView(
  children: [
    Home(),
    Event(
      userRole: widget.userRole,
      initialEvent: widget.initialEvent,
      openedFromNotification: widget.initialEvent != null, 
    ),
    Noti(),
    Chat(),
  ],
),

        bottomNavigationBar: Container(
          color: const Color(0xFF384959),
          child: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Color(0xFF384959),
            tabs: [
              Tab(icon: Icon(Icons.home), text: 'Home'),
              Tab(icon: Icon(Icons.event_rounded), text: 'Event'),
              Tab(icon: Icon(Icons.notifications_none), text: 'Notification'),
              Tab(icon: Icon(Icons.chat), text: 'Chat'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _drawerButton(IconData icon, String label, Widget page) {
    return TextButton.icon(
      onPressed: () {
        Navigator.push(
          context,
          PageRouteBuilder(
            transitionDuration: const Duration(milliseconds: 100),
            reverseTransitionDuration: const Duration(milliseconds: 100),
            pageBuilder: (context, animation, secondaryAnimation) => page,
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
      icon: Icon(icon, color: Colors.black),
      label: Text(label, style: const TextStyle(color: Colors.black)),
    );
  }
}

/// ตัวช่วย ValueListenableBuilder 3 ตัว
class ValueListenableBuilder3<A, B, C> extends StatelessWidget {
  final ValueNotifier<A> first;
  final ValueNotifier<B> second;
  final ValueNotifier<C> third;
  final Widget Function(BuildContext, A?, B?, C?, Widget?) builder;

  const ValueListenableBuilder3({
    super.key,
    required this.first,
    required this.second,
    required this.third,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<A>(
      valueListenable: first,
      builder: (context, valueA, _) {
        return ValueListenableBuilder<B>(
          valueListenable: second,
          builder: (context, valueB, _) {
            return ValueListenableBuilder<C>(
              valueListenable: third,
              builder: (context, valueC, child) {
                return builder(context, valueA, valueB, valueC, child);
              },
            );
          },
        );
      },
    );
  }
}
