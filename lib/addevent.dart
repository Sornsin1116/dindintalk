import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class Addevent extends StatefulWidget {
  const Addevent({super.key});

  @override
  State<Addevent> createState() => _AddeventState();
}

class _AddeventState extends State<Addevent> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _detailController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  DateTime? startDate;
  DateTime? endDate;
  File? _pickedImage;
  bool _submitting = false;

  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final XFile? xfile = await _picker.pickImage(source: ImageSource.gallery);
    if (xfile != null) {
      setState(() => _pickedImage = File(xfile.path));
    }
  }

  Future<void> pickDateRange(BuildContext context) async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2023),
      lastDate: DateTime(2030),
      initialDateRange: startDate != null && endDate != null
          ? DateTimeRange(start: startDate!, end: endDate!)
          : null,
    );

    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
      });
    }
  }

  String formatDateRange(DateTime? start, DateTime? end) {
    if (start == null || end == null) return "Select date range";
    final formatter = DateFormat('dd/MM/yyyy');
    return "${formatter.format(start)}\n${formatter.format(end)}";
  }

  Future<void> _submitEvent() async {
    final title = _titleController.text.trim();
    final description = _detailController.text.trim();
    final location = _locationController.text.trim();

    if (title.isEmpty || location.isEmpty || startDate == null || endDate == null) {
      _showSnack("Please fill in all required fields", isError: true);
      return;
    }

    setState(() => _submitting = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString("token");

      if (token == null) {
        _showSnack("Please login first", isError: true);
        return;
      }

      final uri = Uri.parse("${ApiConfig.baseUrl}/addevents");
      final request = http.MultipartRequest("POST", uri);

      request.headers['Authorization'] = "Bearer $token";
      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['startDate'] = startDate!.toUtc().toIso8601String();
      request.fields['endDate'] = endDate!.toUtc().toIso8601String();
      request.fields['location'] = location;

      if (_pickedImage != null) {
        request.files.add(await http.MultipartFile.fromPath("eventImage", _pickedImage!.path));
      }

      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);

      if (resp.statusCode == 201) {
        _showSnack("Event created successfully");
        Navigator.pop(context, true);
      } else {
        _showSnack("Error: ${resp.body}", isError: true);
      }
    } catch (e) {
      _showSnack("Error: $e", isError: true);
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
    return DefaultTabController(
      length: 1,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: _appbar(),
        body: _body(),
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
            onPressed: _submitting ? null : _submitEvent,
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

  Widget _body() {
    return SingleChildScrollView(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: "Event title",
                border: InputBorder.none,
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            TextFormField(
              controller: _detailController,
              decoration: const InputDecoration(
                hintText: "Event description",
                border: InputBorder.none,
              ),
              maxLines: null,
            ),
            Divider(height: 1, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            TextFormField(
              controller: _locationController,
              decoration: const InputDecoration(
                hintText: "Event location",
                border: InputBorder.none,
              ),
            ),
            Divider(height: 1, color: Colors.grey.shade300),
            const SizedBox(height: 20),

            Row(
              children: [
                IconButton(
                  onPressed: () => pickDateRange(context),
                  icon: const Icon(Icons.calendar_today_outlined),
                ),
                Expanded(child: Text(formatDateRange(startDate, endDate))),
              ],
            ),
            Divider(height: 1, color: Colors.grey.shade300),
            const SizedBox(height: 20),
            // Image picker
            Row(
              children: [
                IconButton(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_outlined),
                ),
                if (_pickedImage != null)
                  const Text("Image selected", style: TextStyle(color: Colors.green)),
              ],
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
}

