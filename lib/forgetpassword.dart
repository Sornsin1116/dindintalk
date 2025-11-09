import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'login.dart';

class Forgetpassword extends StatefulWidget {
  const Forgetpassword({super.key});

  @override
  State<Forgetpassword> createState() => _ForgetpasswordState();
}

class _ForgetpasswordState extends State<Forgetpassword> {
  final TextEditingController _studentIdController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _rePasswordController = TextEditingController();

  String? _errorMessage;
  bool _isLoading = false;
  bool _isError = true; // true = ข้อความสีแดง, false = ข้อความสีเขียว

  Future<void> _resetPassword() async {
    String studentId = _studentIdController.text.trim();
    String password = _passwordController.text;
    String rePassword = _rePasswordController.text;

    if (studentId.isEmpty || password.isEmpty || rePassword.isEmpty) {
      setState(() {
        _errorMessage = "Please fill all fields.";
        _isError = true;
      });
      return;
    }

    if (password != rePassword) {
      setState(() {
        _errorMessage = "Passwords do not match.";
        _isError = true;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final dbRef = FirebaseDatabase.instance.ref().child('users');

      final snapshot = await dbRef.get();
      if (!snapshot.exists) {
        setState(() {
          _errorMessage = "No users found.";
          _isError = true;
        });
        return;
      }

      final users = Map<String, dynamic>.from(snapshot.value as Map);

      String? userId;
      users.forEach((key, value) {
        if (value['username'] == studentId) {
          userId = key;
        }
      });

      if (userId == null) {
        setState(() {
          _errorMessage = "Student ID not found.";
          _isError = true;
        });
        return;
      }

      await dbRef.child(userId!).update({'password': password});

      // แสดงข้อความสำเร็จ
      setState(() {
        _errorMessage = "Password reset successfully!";
        _isError = false;
      });

      // เลื่อนกลับไปหน้า Login หลัง 2 วินาที
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const Login()),
        );
      });

    } catch (e) {
      setState(() {
        _errorMessage = "Error updating password: $e";
        _isError = true;
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(''),
        automaticallyImplyLeading: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Forget Password',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 32),
            TextField(
              controller: _studentIdController,
              decoration: const InputDecoration(
                labelText: 'STUDENT ID',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'NEW PASSWORD',
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _rePasswordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'RE-ENTER PASSWORD',
              ),
            ),
            const SizedBox(height: 24),
            if (_errorMessage != null) ...[
              Text(
                _errorMessage!,
                style: TextStyle(color: _isError ? Colors.red : Colors.green),
              ),
              const SizedBox(height: 16),
            ],
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _resetPassword,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber[700],
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.black)
                    : const Text(
                        'Confirm',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
