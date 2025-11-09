import 'dart:convert';
import 'package:dindintalk/api_config.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dindintalk/forgetpassword.dart';
import 'package:dindintalk/navadmin.dart';
import 'package:dindintalk/navbar.dart';
import 'package:dindintalk/navstaff.dart';
import 'package:dindintalk/terms.dart';
import 'package:flutter/material.dart';

class User {
  final String username;
  final String password;
  final int id;  
  final int role;

  User({
    required this.username,
    required this.password,
    required this.role,
    required this.id,
  });
}

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _errorMessage;

 void _login() async {
  final username = _usernameController.text.trim();
  final password = _passwordController.text;

  print("🔹 Attempting login with username: $username");

  if (username.isEmpty || password.isEmpty) {
    setState(() {
      _errorMessage = "Please enter username and password.";
    });
    print("⚠️ Username or password is empty");
    return;
  }

  try {
    final response = await http.post(
      Uri.parse("${ApiConfig.baseUrl}/login"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"username": username, "password": password}),
    );

    print("🔹 Response status: ${response.statusCode}");
    print("🔹 Response body: ${response.body}");

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final token = data["token"];
      final user = data["user"];

      if (token == null || user == null) {
        print("❌ Token or user data is null");
        setState(() {
          _errorMessage = "Invalid server response.";
        });
        return;
      }

      print("✅ Login successful. User: ${user['username']}, Role: ${user['role']}");

      final int userId = int.parse(user["user_id"].toString());
      final int role = user["role"];

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString("token", token);
      await prefs.setInt("user_id", userId);
      await prefs.setInt("role", role);
      await prefs.setString("username", user["username"]);

      late Widget nextPage;
      switch (role) {
        case 1:
          nextPage = Navbar(userId: userId, userRole: role);
          break;
        case 2:
          nextPage = Navadmin(userId: userId, userRole: role);
          break;
        case 3:
          nextPage = Navstaff(userId: userId, userRole: role);
          break;
        default:
          nextPage = Navbar(userId: userId, userRole: role);
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => Terms(
            onAccepted: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => nextPage),
                (route) => false,
              );
            },
          ),
        ),
      );
    } else {
      final errorData = jsonDecode(response.body);
      print("❌ Login failed: ${errorData['error']}");
      setState(() {
        _errorMessage = errorData["error"] ?? "Login failed.";
      });
    }
  } catch (e) {
    print("❌ Exception during login: $e");
    setState(() {
      _errorMessage = "Error: $e";
    });
  }
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 100),
              const Text(
                'Login',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 40),
              TextField(
                controller: _usernameController,
                decoration: const InputDecoration(
                  labelText: 'STUDENT ID',
                  labelStyle: TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                obscureText: true,
                controller: _passwordController,
                decoration: const InputDecoration(
                  labelText: 'PASSWORD',
                  labelStyle: TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const Forgetpassword()),
                    );
                  },
                  child: const Text(
                    'Forgot password ?',
                    style: TextStyle(
                      color: Colors.blue,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // login btn
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _login,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber[700],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Login',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),

              // login error
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
              ],

              // google login
              const SizedBox(height: 20),
              const Center(child: Text("Or")),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: Image.asset(
                    'assets/images/Google.png',
                    height: 20,
                  ),
                  label: const Text(
                    'Login with Google',
                    style: TextStyle(color: Colors.black),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: Colors.black),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
