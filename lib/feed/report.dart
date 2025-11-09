import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dindintalk/api_config.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key, required int postId});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  String? _selectedReason;
  final TextEditingController _othersController = TextEditingController();

  final List<String> _reportReasons = [
    "Scam",
    "Bullying",
    "Suicide",
    "Violence",
    "Sexual activity",
    "Others"
  ];

  bool get _isSendEnabled {
    if (_selectedReason == null) return false;
    if (_selectedReason == "Others" && _othersController.text.trim().isEmpty) {
      return false;
    }
    return true;
  }

  @override
  void initState() {
    super.initState();
    _othersController.addListener(() {
      setState(() {}); // อัปเดตปุ่มเมื่อพิมพ์ในช่อง Others
    });

    // ดึงข้อมูล report ทั้งหมด
    fetchAllReports();
  }

  Future<void> fetchAllReports() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('token');
      if (token == null) {
        debugPrint("❌ Token not found");
        return;
      }

      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/reports'),
        headers: {'Authorization': 'Bearer $token'},
      );

      debugPrint('🔹 Fetch all reports status: ${res.statusCode}');
      debugPrint('🔹 Fetch all reports body: ${res.body}');

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final reports = data['reports'] as List<dynamic>? ?? [];
        debugPrint('Total reports: ${reports.length}');

        for (var report in reports) {
          debugPrint(
              'ReportID: ${report['reportID']}, PostID: ${report['postID']}, By: ${report['reportedBy']}, Reason: ${report['reason']}, Details: ${report['details']}, Date: ${report['datetime']}');
        }
      } else {
        debugPrint('Failed to fetch reports: ${res.body}');
      }
    } catch (e) {
      debugPrint('❌ Error fetching reports: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          "report",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Divider(
            height: 1.0,
            thickness: 1.0,
            color: Colors.grey.shade300,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Why are you reporting this post?",
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 14),
            ..._reportReasons.map((reason) => RadioListTile(
                  contentPadding: const EdgeInsets.only(left: 0),
                  dense: true,
                  visualDensity: VisualDensity.compact,
                  activeColor: const Color(0xFF384959),
                  title: Text(reason),
                  value: reason,
                  groupValue: _selectedReason,
                  onChanged: (value) {
                    setState(() {
                      _selectedReason = value.toString();
                    });
                  },
                )),
            if (_selectedReason == "Others")
              Padding(
                padding: const EdgeInsets.only(top: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: TextField(
                        controller: _othersController,
                        maxLines: 5,
                        maxLength: 150,
                        decoration: const InputDecoration(
                          hintText: "Type here...",
                          border: InputBorder.none,
                          counterText: "",
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        "${_othersController.text.length}/150",
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _isSendEnabled
                        ? const Color(0xFF8E1616)
                        : Colors.grey.shade400,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  onPressed: _isSendEnabled
                      ? () {
                          debugPrint("Report reason: $_selectedReason");
                          if (_selectedReason == "Others") {
                            debugPrint("Other reason: ${_othersController.text}");
                          }
                          final reportResult = _selectedReason == "Others"
                              ? _othersController.text
                              : _selectedReason;

                          Navigator.pop(context, reportResult);
                        }
                      : null,
                  child: const Text(
                    "SEND",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
