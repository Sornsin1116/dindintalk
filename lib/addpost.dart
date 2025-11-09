import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class Addpost extends StatefulWidget {
  const Addpost({super.key});

  @override
  State<Addpost> createState() => _AddpostState();
}

class _AddpostState extends State<Addpost> {
  String? SelectCategory = "General";
  bool DropdownOpen = false;
  final TextEditingController _textCtrl = TextEditingController();
  File? _pickedImage;
  bool _submitting = false;

  final ImagePicker _picker = ImagePicker();

  final Map<String, int> _categoryToId = const {
    'General': 1,
    'Education': 2,
    'Sport & Health': 3,
    'Beauty': 4,
    'Love & relationship': 5,
    'Arts': 6,
  };

  Future<void> _pickImage() async {
    final XFile? xfile = await _picker.pickImage(source: ImageSource.gallery);
    if (xfile != null) {
      setState(() => _pickedImage = File(xfile.path));
    }
  }

  Future<void> _submitPost() async {
    final text = _textCtrl.text.trim();
    final catId = _categoryToId[SelectCategory] ?? 1;

    if (text.isEmpty && _pickedImage == null) {
      _showSnack("กรุณาใส่ข้อความหรือเลือกรูป", isError: true);
      return;
    }

    setState(() => _submitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        _showSnack("กรุณา login ก่อน", isError: true);
        return;
      }

      final uri = Uri.parse("${ApiConfig.baseUrl}/addPost");
      final request = http.MultipartRequest("POST", uri);

      request.headers['Authorization'] = "Bearer $token";
      request.fields['text'] = text;
      request.fields['Catid'] = catId.toString();

      if (_pickedImage != null) {
        request.files.add(await http.MultipartFile.fromPath("img", _pickedImage!.path));
      }

      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);

      if (resp.statusCode == 201) {
        _showSnack("โพสต์สำเร็จ");
        Navigator.pop(context, true);
      } else {
        _showSnack("Error: ${resp.body}", isError: true);
      }
    } catch (e) {
      _showSnack("เกิดข้อผิดพลาด: $e", isError: true);
    } finally {
      setState(() => _submitting = false);
    }
  }

  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: isError ? Colors.red : Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categoryToId.keys.toList();

    return DefaultTabController(
      length: 1,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _appbar(),
        body: _body(categories),
      ),
    );
  }

  PreferredSizeWidget _appbar() {
    return AppBar(
      automaticallyImplyLeading: false,
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("CANCEL", style: TextStyle(color: Colors.red)),
          ),
          Image.asset("assets/images/dindin.png", width: 40),
          ElevatedButton(
            onPressed: _submitting ? null : _submitPost,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.black,
              backgroundColor: const Color(0xFFF2B949),
              minimumSize: const Size(80, 30),
            ),
            child: _submitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text("Post"),
          ),
        ],
      ),
      backgroundColor: Colors.white,
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Divider(height: 1, color: Colors.grey.shade300),
      ),
    );
  }

  Widget _body(List<String> categories) {
    return SingleChildScrollView(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () {
                setState(() => DropdownOpen = true);
                _showCategory(context, categories);
              },
              child: Row(
                children: [
                  const Icon(Icons.face),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
                      child: Row(
                        children: [
                          Text(SelectCategory ?? "General", style: const TextStyle(fontSize: 16)),
                          Icon(DropdownOpen ? Icons.arrow_drop_up : Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            TextFormField(
              controller: _textCtrl,
              decoration: const InputDecoration(
                hintText: 'What are you thinking?',
                border: InputBorder.none,
              ),
              maxLength: 150,
              maxLines: null,
              buildCounter: (
                BuildContext context, {
                required int currentLength,
                required bool isFocused,
                required int? maxLength,
              }) {
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: _pickImage,
                      icon: const Icon(Icons.image_outlined),
                    ),
                    Text("$currentLength / $maxLength"),
                  ],
                );
              },
            ),
            if (_pickedImage != null) ...[
              const SizedBox(height: 10),
              Image.file(_pickedImage!, height: 200),
            ],
            Divider(height: 1, color: Colors.grey.shade300),
          ],
        ),
      ),
    );
  }

  void _showCategory(BuildContext context, List<String> categories) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            children: [
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text("Select your topic", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ),
              Expanded(
                child: ListView.separated(
                  itemCount: categories.length,
                  separatorBuilder: (_, __) => Divider(height: 1, color: Colors.grey.shade300),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    return RadioListTile<String>(
                      title: Text(category),
                      value: category,
                      groupValue: SelectCategory,
                      onChanged: (value) {
                        setState(() {
                          SelectCategory = value;
                          DropdownOpen = false;
                        });
                        Navigator.pop(context);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() => setState(() => DropdownOpen = false));
  }
}
