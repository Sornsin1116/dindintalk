import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';
import 'package:dindintalk/feed/event.dart';

class Editevent extends StatefulWidget {
  final EventModel event;

  const Editevent({super.key, required this.event});

  @override
  State<Editevent> createState() => _EditeventState();
}

class _EditeventState extends State<Editevent> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _detailController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();

  DateTime? startDate;
  DateTime? endDate;
  File? _pickedImage;
  String? _oldImage;
  bool _submitting = false;

  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final e = widget.event;
    _titleController.text = e.title;
    _detailController.text = e.description;
    _locationController.text = e.location;
    startDate = e.startDate;
    endDate = e.endDate;
    _oldImage = e.eventImage;
  }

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

  Future<void> _updateEvent() async {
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

      final uri = Uri.parse("${ApiConfig.baseUrl}/updateevent/${widget.event.eventId}");
      final request = http.MultipartRequest("PUT", uri);

      request.headers['Authorization'] = "Bearer $token";
      request.fields['title'] = title;
      request.fields['description'] = description;
      request.fields['location'] = location;
      request.fields['startDate'] = startDate!.toUtc().toIso8601String();
      request.fields['endDate'] = endDate!.toUtc().toIso8601String();

      // ถ้ามีรูปใหม่
      if (_pickedImage != null) {
        request.files.add(await http.MultipartFile.fromPath("eventImage", _pickedImage!.path));
      } else if (_oldImage == null) {
        request.fields['eventImage'] = "null"; // ลบรูปเดิม
      }

      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);

      if (resp.statusCode == 200) {
        _showSnack("Event updated successfully");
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
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _appbar(),
      body: _body(),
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
          const Text("Edit Event", style: TextStyle(color: Colors.black)),
          ElevatedButton(
            onPressed: _submitting ? null : _updateEvent,
            style: ElevatedButton.styleFrom(
              foregroundColor: Colors.black,
              backgroundColor: const Color(0xFFF2B949),
              minimumSize: const Size(80, 30),
            ),
            child: _submitting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text("Save"),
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
            Row(
              children: [
                IconButton(
                  onPressed: _pickImage,
                  icon: const Icon(Icons.image_outlined),
                ),
                if (_pickedImage != null)
                  const Text("Image selected", style: TextStyle(color: Colors.green))
                else if (_oldImage != null)
                  const Text("Old image retained", style: TextStyle(color: Colors.grey))
                else
                  const Text("No image", style: TextStyle(color: Colors.red)),
              ],
            ),
            if (_pickedImage != null)
              ...[
                const SizedBox(height: 10),
                Stack(
                  children: [
                    Image.file(_pickedImage!, height: 200),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => setState(() => _pickedImage = null),
                      ),
                    ),
                  ],
                ),
              ]
            else if (_oldImage != null)
              ...[
                const SizedBox(height: 10),
                Stack(
                  children: [
                    Image.network("${ApiConfig.baseUrl}/images/$_oldImage", height: 200),
                    Positioned(
                      top: 5,
                      right: 5,
                      child: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => setState(() => _oldImage = null),
                      ),
                    ),
                  ],
                ),
              ],
            Divider(height: 1, color: Colors.grey.shade300),
          ],
        ),
      ),
    );
  }
}
