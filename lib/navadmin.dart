import 'dart:convert';
import 'package:dindintalk/dashboard.dart';
import 'package:dindintalk/reportview.dart';
import 'package:flutter/material.dart';
import 'package:dindintalk/feed/chat.dart';
import 'package:dindintalk/feed/event.dart';
import 'package:dindintalk/feed/home/home.dart';
import 'package:dindintalk/feed/noti.dart';
import 'package:dindintalk/login.dart';
import 'package:dindintalk/slidetab/setting.dart';
import 'package:dindintalk/slidetab/st_bookmark.dart';
import 'package:dindintalk/slidetab/st_post.dart';
import 'package:dindintalk/slidetab/st_response.dart';
import 'package:http/http.dart' as http;
import 'package:dindintalk/api_config.dart';

class Navadmin extends StatefulWidget {
  final int userId;
  final int userRole;

  const Navadmin({
    super.key,
    required this.userId,
    required this.userRole,
  });

  @override
  State<Navadmin> createState() => _NavbarState();
}

class _NavbarState extends State<Navadmin> {
  bool light0 = true;
  bool light1 = true;

  String? displayName;
  String? pfImage;
  String? username;
  int? role;

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    try {
      final response = await http.get(Uri.parse("${ApiConfig.baseUrl}/users"));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final userData = data[widget.userId.toString()];

        if (userData != null) {
          setState(() {
            displayName = userData['displayname'];
            pfImage = userData['pfimage']?.trim();
            role = userData['role'];
            username = userData['username'];
          });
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
    ImageProvider imageProvider = pfImage != null && pfImage!.isNotEmpty
        ? NetworkImage("${ApiConfig.baseUrl}/images/${pfImage!}")
        : const AssetImage('assets/images/profile/pfp01.jpg');

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          centerTitle: true,
          title: Image.asset(
            'assets/images/dindin.png',
            width: 40,
          ),
          backgroundColor: Colors.white,
        ),

        // Slide menu
        drawer: Drawer(
          child: Column(
            children: [
              DrawerHeader(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () {},
                          child: CircleAvatar(
                            backgroundImage: imageProvider,
                            radius: 33,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 60, left: 15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(displayName ?? 'Username'),
                              Row(
                                children: [
                                  Text(username ?? 'Admin'),
                                ],
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(left: 25),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // userpost
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                  transitionDuration:
                                      const Duration(milliseconds: 100),
                                  reverseTransitionDuration:
                                      const Duration(milliseconds: 100),
                                  pageBuilder: (context, animation,
                                          secondaryAnimation) =>
                                      const StPost(),
                                  transitionsBuilder: (context, animation,
                                      secondaryAnimation, child) {
                                    const begin = Offset(0.0, 1.0);
                                    const end = Offset.zero;
                                    final tween = Tween(begin: begin, end: end);

                                    return SlideTransition(
                                      position: animation.drive(tween),
                                      child: child,
                                    );
                                  }),
                            );
                          },
                          icon: const Icon(
                            Icons.person,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Post',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                  transitionDuration:
                                      const Duration(milliseconds: 100),
                                  reverseTransitionDuration:
                                      const Duration(milliseconds: 100),
                                  pageBuilder: (context, animation,
                                          secondaryAnimation) =>
                                      const StResponse(),
                                  transitionsBuilder: (context, animation,
                                      secondaryAnimation, child) {
                                    const begin = Offset(0.0, 1.0);
                                    const end = Offset.zero;
                                    final tween = Tween(begin: begin, end: end);

                                    return SlideTransition(
                                      position: animation.drive(tween),
                                      child: child,
                                    );
                                  }),
                            );
                          },
                          icon: const Icon(
                            Icons.replay_outlined,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Response',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                        // Bookmark
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                  transitionDuration:
                                      const Duration(milliseconds: 100),
                                  reverseTransitionDuration:
                                      const Duration(milliseconds: 100),
                                  pageBuilder: (context, animation,
                                          secondaryAnimation) =>
                                      const StBookmark(),
                                  transitionsBuilder: (context, animation,
                                      secondaryAnimation, child) {
                                    const begin = Offset(0.0, 1.0);
                                    const end = Offset.zero;
                                    final tween = Tween(begin: begin, end: end);

                                    return SlideTransition(
                                      position: animation.drive(tween),
                                      child: child,
                                    );
                                  }),
                            );
                          },
                          icon: const Icon(
                            Icons.bookmark,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Bookmark',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                        // dashboard
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                  transitionDuration:
                                      const Duration(milliseconds: 100),
                                  reverseTransitionDuration:
                                      const Duration(milliseconds: 100),
                                  pageBuilder: (context, animation,
                                          secondaryAnimation) =>
                                      const Dashboard(),
                                  transitionsBuilder: (context, animation,
                                      secondaryAnimation, child) {
                                    const begin = Offset(0.0, 1.0);
                                    const end = Offset.zero;
                                    final tween = Tween(begin: begin, end: end);

                                    return SlideTransition(
                                      position: animation.drive(tween),
                                      child: child,
                                    );
                                  }),
                            );
                          },
                          icon: const Icon(
                            Icons.data_saver_off_sharp,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Dashboard',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),
                        // report
                        TextButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              PageRouteBuilder(
                                  transitionDuration:
                                      const Duration(milliseconds: 100),
                                  reverseTransitionDuration:
                                      const Duration(milliseconds: 100),
                                  pageBuilder: (context, animation,
                                          secondaryAnimation) =>
                                      const Reportview(),
                                  transitionsBuilder: (context, animation,
                                      secondaryAnimation, child) {
                                    const begin = Offset(0.0, 1.0);
                                    const end = Offset.zero;
                                    final tween = Tween(begin: begin, end: end);

                                    return SlideTransition(
                                      position: animation.drive(tween),
                                      child: child,
                                    );
                                  }),
                            );
                          },
                          icon: const Icon(
                            Icons.flag_sharp,
                            color: Colors.black,
                          ),
                          label: const Text(
                            'Report',
                            style: TextStyle(color: Colors.black),
                          ),
                        ),

                        TextButton.icon(
                            onPressed: () {
                              Navigator.push(
                                context,
                                PageRouteBuilder(
                                    transitionDuration:
                                        const Duration(milliseconds: 100),
                                    reverseTransitionDuration:
                                        const Duration(milliseconds: 100),
                                    pageBuilder: (context, animation,
                                            secondaryAnimation) =>
                                        const Setting(),
                                    transitionsBuilder: (context, animation,
                                        secondaryAnimation, child) {
                                      const begin = Offset(0.0, 1.0);
                                      const end = Offset.zero;
                                      final tween =
                                          Tween(begin: begin, end: end);

                                      return SlideTransition(
                                        position: animation.drive(tween),
                                        child: child,
                                      );
                                    }),
                              );
                            },
                            icon: const Icon(
                              Icons.settings,
                              color: Colors.black,
                            ),
                            label: const Text(
                              'Setting',
                              style: TextStyle(color: Colors.black),
                            )),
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
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (context) => const Login()),
                              );
                            },
                            icon: const Icon(Icons.logout_outlined,
                                color: Colors.red),
                            label: const Text('Logout',
                                style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        body: TabBarView(
          children: [
            Home(),
            Event(userRole: widget.userRole),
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
              Tab(
                icon: Icon(Icons.home),
                text: 'Home',
              ),
              Tab(
                icon: Icon(Icons.event_rounded),
                text: 'Event',
              ),
              Tab(
                icon: Icon(Icons.notifications_none),
                text: 'Notification',
              ),
              Tab(
                icon: Icon(Icons.chat),
                text: 'Chat',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
