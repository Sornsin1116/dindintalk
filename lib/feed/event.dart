import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/editevent.dart';
import 'package:flutter/services.dart';

class EventModel {
  final int eventId;
  final String title;
  final String description;
  final String location;
  final DateTime startDate;
  final DateTime endDate;
  final String eventImage;

  EventModel({
    required this.eventId,
    required this.title,
    required this.description,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.eventImage,
  });

  factory EventModel.fromJson(Map<String, dynamic> json) {
    return EventModel(
      eventId: json['eventId'],
      title: json['title'],
      description: json['description'],
      location: json['location'],
      startDate: DateTime.parse(json['startDate']),
      endDate: DateTime.parse(json['endDate']),
      eventImage: json['eventImage'],
    );
  }
}

Future<List<EventModel>> fetchEvents() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  String? token = prefs.getString('token');

  if (token == null) throw Exception('No token found');

  final response = await http.get(
    Uri.parse('${ApiConfig.baseUrl}/events'),
    headers: {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    },
  );

  if (response.statusCode == 200) {
    final List data = jsonDecode(response.body);
    return data.map((json) => EventModel.fromJson(json)).toList();
  } else {
    throw Exception('Failed to load events');
  }
}

class Event extends StatefulWidget {
  final int userRole;
  final EventModel? initialEvent;
  final bool openedFromNotification;

  const Event({
    super.key,
    required this.userRole,
    this.initialEvent,
    this.openedFromNotification = false,
  });

  @override
  State<Event> createState() => _EventState();

  static void openFromNotification(
      BuildContext context, EventModel event, int userRole) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => Event(
          userRole: userRole,
          initialEvent: event,
          openedFromNotification: true,
        ),
      ),
    );
  }
}

class _EventState extends State<Event> {
  bool _popupOpened = false;
  TextEditingController _searchController = TextEditingController();
  List<EventModel> allEvents = [];
  List<EventModel> filteredEvents = [];
  DateTime? selectedMonthYear;
  bool isLoading = true;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(filterEvents);

    if (widget.openedFromNotification && widget.initialEvent != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !_popupOpened) {
          _popupOpened = true;
          showEventDetailSheet(widget.initialEvent!);
        }
      });
    }

    loadEvents();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> loadEvents() async {
    try {
      allEvents = await fetchEvents();
      filteredEvents = List.from(allEvents);
    } catch (e) {
      print(e);
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> refreshEvents() async {
    await loadEvents();
  }

  void filterEvents() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (selectedMonthYear == null) {
        filteredEvents =
            allEvents.where((event) => event.title.toLowerCase().contains(query)).toList();
      } else {
        filteredEvents = allEvents.where((event) {
          final titleMatch = event.title.toLowerCase().contains(query);
          final monthMatch = isEventInSelectedMonth(event, selectedMonthYear!);
          return titleMatch && monthMatch;
        }).toList();
      }
    });
  }

  bool isEventInSelectedMonth(EventModel event, DateTime selectedMonthYear) {
    final start = event.startDate;
    final end = event.endDate;
    final monthStart = DateTime(
      selectedMonthYear.year,
      selectedMonthYear.month,
      1,
    );
    final monthEnd = DateTime(
      selectedMonthYear.year,
      selectedMonthYear.month + 1,
      1,
    ).subtract(const Duration(days: 1));
    return start.isBefore(monthEnd.add(const Duration(days: 1))) &&
        end.isAfter(monthStart.subtract(const Duration(days: 1)));
  }

  String _monthName(int month) {
    const monthNames = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return monthNames[month - 1];
  }

  String formatMonthYear(DateTime? date) =>
      date == null ? "All Events" : "${_monthName(date.month)} ${date.year}";

  void showMonthPicker() {
    int selectedMonth = selectedMonthYear?.month ?? DateTime.now().month;
    int selectedYear = selectedMonthYear?.year ?? DateTime.now().year;
    final years = List<int>.generate(10, (i) => 2023 + i);

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Container(
                height: 350,
                padding: EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                child: Column(
                  children: [
                    Text(
                      '${_monthName(selectedMonth)} $selectedYear',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    SizedBox(height: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: selectedMonth - 1,
                              ),
                              itemExtent: 32,
                              onSelectedItemChanged: (index) {
                                setStateDialog(() {
                                  selectedMonth = index + 1;
                                });
                              },
                              children: List.generate(
                                12,
                                (index) =>
                                    Center(child: Text(_monthName(index + 1))),
                              ),
                            ),
                          ),
                          Expanded(
                            child: CupertinoPicker(
                              scrollController: FixedExtentScrollController(
                                initialItem: years.indexOf(selectedYear),
                              ),
                              itemExtent: 32,
                              onSelectedItemChanged: (index) {
                                setStateDialog(() {
                                  selectedYear = years[index];
                                });
                              },
                              children: years
                                  .map((y) => Center(child: Text(y.toString())))
                                  .toList(),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            setState(() {
                              selectedMonthYear = null;
                              filterEvents();
                            });
                            Navigator.of(context).pop();
                          },
                          child: Text('All Events'),
                        ),
                        Row(
                          children: [
                            TextButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text('Cancel'),
                            ),
                            SizedBox(width: 8),
                            ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  selectedMonthYear = DateTime(
                                    selectedYear,
                                    selectedMonth,
                                  );
                                  filterEvents();
                                });
                                Navigator.of(context).pop();
                              },
                              child: Text('OK'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ฟังก์ชัน fullscreen image สำหรับ popup
  void showFullImage(String imageUrl) {
    showDialog(
      context: context,
      builder: (context) {
        return GestureDetector(
          onTap: () => Navigator.of(context).pop(),
          child: Container(
            color: Colors.black,
            alignment: Alignment.center,
            child: InteractiveViewer(
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.broken_image,
                  size: 100,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Popup event
  void showEventDetailSheet(EventModel event) async {
    if (_popupOpened) return;

    _popupOpened = true;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        builder: (context, scrollController) {
          return SingleChildScrollView(
            controller: scrollController,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Colors.grey[300],
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // เพิ่ม GestureDetector เฉพาะ popup
                  GestureDetector(
                    onTap: () => showFullImage(
                        '${ApiConfig.baseUrl}/images/${event.eventImage}'),
                    child: Container(
                      height: 300,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        image: DecorationImage(
                          image: NetworkImage(
                              '${ApiConfig.baseUrl}/images/${event.eventImage}'),
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                 
                  const SizedBox(height: 16),
                  const Text(
                    'Description',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    event.description,
                    style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Location: ${event.location}',
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );

    _popupOpened = false;
  }

  Future<void> deleteEvent(int eventId) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    String? token = prefs.getString('token');
    if (token == null) return;

    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/events/$eventId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Event deleted successfully')));
        refreshEvents();
      } else {
        final data = jsonDecode(response.body);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['error'] ?? 'Failed to delete event')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    String formatDate(DateTime d) =>
        "${d.day} ${_monthName(d.month)} ${d.year}";

    return Scaffold(
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: isLoading
            ? Center(child: CircularProgressIndicator())
            : Container(
                color: Colors.white,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search',
                          prefixIcon: Icon(Icons.search),
                          filled: true,
                          fillColor: Colors.grey.shade200,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today, size: 18),
                          SizedBox(width: 8),
                          Text(
                            formatMonthYear(selectedMonthYear),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Spacer(),
                          IconButton(
                            icon: Icon(Icons.arrow_drop_down),
                            onPressed: showMonthPicker,
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: 8),
                    Expanded(
                      child: filteredEvents.isEmpty
                          ? Center(child: Text('No events found.'))
                          : ListView.builder(
                              itemCount: filteredEvents.length,
                              itemBuilder: (context, index) {
                                final event = filteredEvents[index];
                                return GestureDetector(
                                  onTap: () => showEventDetailSheet(event),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    child: Card(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      elevation: 2,
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              height: 150,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                image: DecorationImage(
                                                  image: NetworkImage(
                                                    '${ApiConfig.baseUrl}/images/${event.eventImage}',
                                                  ),
                                                  fit: BoxFit.cover,
                                                ),
                                              ),
                                            ),
                                            SizedBox(height: 10),
                                            Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.spaceBetween,
                                              children: [
                                                Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      event.title,
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                    SizedBox(height: 4),
                                                    Text(
                                                      "${formatDate(event.startDate)} - ${formatDate(event.endDate)}",
                                                      style: TextStyle(
                                                        color: Colors.redAccent,
                                                        fontSize: 12,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                widget.userRole == 3
                                                    ? PopupMenuButton<String>(
                                                        onSelected: (value) {
                                                          if (value == 'edit') {
                                                            Navigator.push(
                                                              context,
                                                              MaterialPageRoute(
                                                                builder: (_) =>
                                                                    Editevent(
                                                                      event:
                                                                          event,
                                                                    ),
                                                              ),
                                                            ).then((updated) {
                                                              if (updated == true)
                                                                refreshEvents();
                                                            });
                                                          } else if (value ==
                                                              'delete') {
                                                            deleteEvent(
                                                              event.eventId,
                                                            );
                                                          }
                                                        },
                                                        itemBuilder: (context) => [
                                                          const PopupMenuItem(
                                                            value: 'edit',
                                                            child: Text('Edit'),
                                                          ),
                                                          const PopupMenuItem(
                                                            value: 'delete',
                                                            child: Text(
                                                              'Delete',
                                                              style: TextStyle(
                                                                color: Colors.red,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                        icon: const Icon(
                                                          Icons
                                                              .more_vert_outlined,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons.notifications_none,
                                                      ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
