import 'dart:convert';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/slidetab/termsread.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class Setting extends StatefulWidget {
  const Setting({super.key});

  @override
  State<Setting> createState() => _SettingState();
}

class _SettingState extends State<Setting> {
  String displayName = "Admin_1";
  String username = "-";
  final TextEditingController _nameController = TextEditingController();
  bool isEditingName = false;
  String? _selectedAssetImage;
  bool hasUnsavedChanges = false;

  final List<String> availableImages = [
    'assets/images/profile/pfp01.PNG',
    'assets/images/profile/pfp02.PNG',
    'assets/images/profile/pfp03.PNG',
    'assets/images/profile/pfp04.PNG',
    'assets/images/profile/pfp05.PNG',
    'assets/images/profile/pfp06.PNG',
    'assets/images/profile/pfp07.PNG',
    'assets/images/profile/pfp08.PNG',
    'assets/images/profile/pfp09.PNG',
    'assets/images/profile/pfp10.PNG',
    'assets/images/profile/pfp11.PNG',
    'assets/images/profile/pfp12.PNG',
    'assets/images/profile/pfp13.PNG',
    'assets/images/profile/pfp14.PNG',
    'assets/images/profile/pfp15.PNG',
    'assets/images/profile/pfp16.PNG',
  ];

  int? userId;
  String? token;

  @override
  void initState() {
    super.initState();
    _nameController.text = displayName;
    _loadUserDataFromToken();
  }

  Future<void> _loadUserDataFromToken() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('token');
    if (token == null) return;

    try {
      final parts = token!.split('.');
      if (parts.length != 3) return;

      final payload = base64Url.normalize(parts[1]);
      final payloadMap = json.decode(utf8.decode(base64Url.decode(payload)));

      userId = int.tryParse(payloadMap['user_id'].toString());
      username = payloadMap['username'] ?? "-";

      final tokenDisplayName = payloadMap['displayname'];
      setState(() {
        displayName = tokenDisplayName ?? displayName;
        _nameController.text = displayName;
      });

      if (userId != null) await _fetchUserFromApi(userId!);
    } catch (e) {
      debugPrint('⚠️ Error decoding token: $e');
    }
  }

  Future<void> _fetchUserFromApi(int id) async {
    try {
      final url = Uri.parse('${ApiConfig.baseUrl}/users/$id');
      final response = await http.get(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          displayName = data['displayname'] ?? displayName;
          _nameController.text = displayName;
          username = data['username'] ?? username;

          final pfImageName = data['pfimage'];
          if (pfImageName != null) {
            _selectedAssetImage = availableImages.firstWhere(
              (img) => img.endsWith(pfImageName),
              orElse: () => availableImages[0],
            );
          }
        });
      } else {
        debugPrint('❌ Failed to fetch user data: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('⚠️ Error fetching user data: $e');
    }
  }

  Future<void> _updateUserData() async {
    if (userId == null) return;

    try {
      // 1️⃣ Update displayname
      final displaynameUrl = Uri.parse(
        '${ApiConfig.baseUrl}/users/$userId/displayname',
      );
      final displaynameResponse = await http.put(
        displaynameUrl,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode({'displayname': displayName}),
      );

      if (displaynameResponse.statusCode == 200) {
        debugPrint('✅ Displayname updated successfully');
      } else {
        debugPrint(
          '❌ Failed to update displayname: ${displaynameResponse.statusCode}',
        );
      }

      // 2️⃣ Update pfimage
      if (_selectedAssetImage != null) {
        final pfimageUrl = Uri.parse(
          '${ApiConfig.baseUrl}/users/$userId/pfimage',
        );
        final pfimageResponse = await http.put(
          pfimageUrl,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $token',
          },
          body: json.encode({'pfimage': _selectedAssetImage!.split('/').last}),
        );

        if (pfimageResponse.statusCode == 200) {
          debugPrint('✅ Profile image updated successfully');
        } else {
          debugPrint(
            '❌ Failed to update profile image: ${pfimageResponse.statusCode}',
          );
        }
      }

      setState(() {
        hasUnsavedChanges = false;
        isEditingName = false;
      });
    } catch (e) {
      debugPrint('⚠️ Error updating user data: $e');
    }
  }

  void _showImageSelector() {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20, horizontal: 24),
                child: Text(
                  'Select profile image',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
              ),
              SizedBox(
                height: 180,
                child: GridView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: availableImages.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                  ),
                  itemBuilder: (context, index) {
                    final img = availableImages[index];
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedAssetImage = img;
                          hasUnsavedChanges = true;
                        });
                        Navigator.pop(context);
                      },
                      child: CircleAvatar(
                        radius: 18,
                        backgroundImage: AssetImage(img),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 1, thickness: 0.5, color: Colors.grey),
              SizedBox(
                height: 50,
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          "Settings",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: hasUnsavedChanges ? _updateUserData : null,
            child: Text(
              'SAVE',
              style: TextStyle(
                color: hasUnsavedChanges ? Colors.red : Colors.grey,
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
        ),
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _showImageSelector,
                  child: CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.grey.shade300,
                    backgroundImage: _selectedAssetImage != null
                        ? AssetImage(_selectedAssetImage!)
                        : null,
                    child: _selectedAssetImage == null
                        ? const Icon(Icons.edit, color: Colors.white)
                        : null,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      isEditingName
                          ? TextField(
                              controller: _nameController,
                              autofocus: true,
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 4,
                                  horizontal: 8,
                                ),
                              ),
                              onSubmitted: (value) {
                                setState(() {
                                  displayName = value.trim();
                                  isEditingName = false;
                                  hasUnsavedChanges = true;
                                });
                              },
                            )
                          : GestureDetector(
                              onTap: () => setState(() => isEditingName = true),
                              child: Row(
                                children: [
                                  Text(
                                    displayName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  const Icon(
                                    Icons.edit,
                                    size: 16,
                                    color: Colors.grey,
                                  ),
                                ],
                              ),
                            ),
                      Text(
                        'ID: $username',
                        style: const TextStyle(color: Colors.lightBlue),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Divider(color: Colors.grey.shade300),
          ListTile(
            title: const Text("Terms of service"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {
              Navigator.push(
                context,
                PageRouteBuilder(
                  transitionDuration: const Duration(milliseconds: 100),
                  reverseTransitionDuration: const Duration(milliseconds: 100),
                  pageBuilder: (context, animation, secondaryAnimation) =>
                      const Termsread(),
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
          ),
          ListTile(
            title: const Text("Contact us"),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final url = Uri.parse('https://reg.mfu.ac.th/contact-us');
              if (await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
          ),
        ],
      ),
    );
  }
}
