import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';
import 'package:dindintalk/api_config.dart';

enum DashboardTab { today, weekly, month }

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  DashboardTab selectedTab = DashboardTab.today;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: const Text('Dashboard', style: TextStyle(color: Colors.black)),
      ),
      body: Column(
        children: [
          _buildTabBar(),
          Expanded(
            child: DashboardContent(tab: selectedTab),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Padding(
      padding: const EdgeInsets.all(8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _tabButton("Today", DashboardTab.today),
          const SizedBox(width: 8),
          _tabButton("Weekly", DashboardTab.weekly),
          const SizedBox(width: 8),
          _tabButton("Month", DashboardTab.month),
        ],
      ),
    );
  }

  Widget _tabButton(String label, DashboardTab tab) {
    final bool isSelected = selectedTab == tab;
    return ElevatedButton(
      onPressed: () {
        setState(() {
          selectedTab = tab;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? const Color(0xFF2D4059) : Colors.white,
        foregroundColor: isSelected ? Colors.white : Colors.black,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF2D4059)),
        ),
      ),
      child: Text(label),
    );
  }
}

// ======================== DASHBOARD CONTENT ==========================

class DashboardContent extends StatefulWidget {
  final DashboardTab tab;
  const DashboardContent({super.key, required this.tab});

  @override
  State<DashboardContent> createState() => _DashboardContentState();
}

class _DashboardContentState extends State<DashboardContent> {
  Map<String, dynamic>? stats;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    fetchStats();
  }

  Future<void> fetchStats() async {
    String range;
    switch (widget.tab) {
      case DashboardTab.today:
        range = "today";
        break;
      case DashboardTab.weekly:
        range = "week";
        break;
      case DashboardTab.month:
        range = "month";
        break;
    }

    try {
      // ✅ fixed URI parse (removed nested Uri.parse)
      final uri = Uri.parse('${ApiConfig.baseUrl}/stats?range=$range');
      final res = await http.get(uri);

      if (res.statusCode == 200) {
        setState(() {
          stats = jsonDecode(res.body);
          loading = false;
        });
      } else {
        print("⚠️ Error: ${res.statusCode}");
      }
    } catch (e) {
      print("❌ fetchStats error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final barData = List<int>.from(stats?["barData"] ?? []);
    final postCount = stats?["postsCount"]?.toString() ?? "0";
    final dateRange = widget.tab == DashboardTab.today
        ? "Today"
        : widget.tab == DashboardTab.weekly
            ? "This Week"
            : "This Month";

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Center(
            child: Text(
          dateRange,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        )),
        const SizedBox(height: 16),
        _buildBarChart(barData, _getLabels(widget.tab), widget.tab),
        const SizedBox(height: 8),
        Center(child: Text('Number of Post : $postCount')),
        const Divider(height: 32),
        _buildPieChart(stats!),
        const SizedBox(height: 8),
        _buildLegend(stats!),
        const Divider(height: 32),
        Text('Number of Report : ${stats?["reportsCount"] ?? 0}',
            style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _buildReportRow(stats?["reportBreakdown"]),
      ],
    );
  }

  List<String> _getLabels(DashboardTab tab) {
    switch (tab) {
      case DashboardTab.today:
        return ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      case DashboardTab.weekly:
        return ['M', 'T', 'W', 'TH', 'F', 'S', 'S'];
      case DashboardTab.month:
        return ['W1', 'W2', 'W3', 'W4'];
    }
  }

  Widget _buildBarChart(List<int> data, List<String> labels, DashboardTab tab) {
    return SizedBox(
      height: 200,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: true)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() < labels.length) {
                    return Text(labels[value.toInt()],
                        style: const TextStyle(fontSize: 10));
                  }
                  return const Text('');
                },
              ),
            ),
          ),
          borderData: FlBorderData(show: false),
          barGroups: data
              .asMap()
              .map((i, value) => MapEntry(
                  i,
                  BarChartGroupData(x: i, barRods: [
                    BarChartRodData(
                        toY: value.toDouble(), color: const Color(0xFF4F6272))
                  ])))
              .values
              .toList(),
        ),
      ),
    );
  }

  Widget _buildPieChart(Map<String, dynamic> stats) {
    return SizedBox(
      height: 160,
      child: PieChart(
        PieChartData(
          sections: [
            PieChartSectionData(value: stats["likesCount"]?.toDouble() ?? 0, color: const Color(0xFF4F6272), radius: 30),
            PieChartSectionData(value: stats["reportsCount"]?.toDouble() ?? 0, color: const Color(0xFF6C7A89), radius: 30),
            PieChartSectionData(value: stats["commentsCount"]?.toDouble() ?? 0, color: const Color(0xFF90A4AE), radius: 30),
            PieChartSectionData(value: stats["bookmarksCount"]?.toDouble() ?? 0, color: const Color(0xFFB0BEC5), radius: 30),
          ],
          sectionsSpace: 2,
          centerSpaceRadius: 40,
        ),
      ),
    );
  }

  Widget _buildLegend(Map<String, dynamic> stats) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _LegendItem(color: const Color(0xFF4F6272), label: 'Likes ${stats["likesCount"]}'),
            _LegendItem(color: const Color(0xFF6C7A89), label: 'Reports ${stats["reportsCount"]}'),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _LegendItem(color: const Color(0xFF90A4AE), label: 'Comments ${stats["commentsCount"]}'),
            _LegendItem(color: const Color(0xFFB0BEC5), label: 'Bookmarks ${stats["bookmarksCount"]}'),
          ],
        ),
      ],
    );
  }

  Widget _buildReportRow(Map<String, dynamic>? report) {
    if (report == null) return const SizedBox();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: report.entries
          .map((e) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text("• ${e.key} : ${e.value}"),
              ))
          .toList(),
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(width: 12, height: 12, color: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
