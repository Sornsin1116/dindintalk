import 'package:flutter/material.dart';
import 'package:dindintalk/api_config.dart';
import 'package:dindintalk/feed/event.dart';

bool _popupOpened = false; // เก็บสถานะ popup ที่นี่

Future<void> showEventDetailPopup(BuildContext context, EventModel event) async {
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
                Text(event.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                const SizedBox(height: 12),
                Container(
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    image: DecorationImage(
                      image: NetworkImage('${ApiConfig.baseUrl}/images/${event.eventImage}'),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  "${event.startDate} - ${event.endDate}",
                  style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 16),
                const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Text(event.description, style: TextStyle(fontSize: 14, color: Colors.grey[800])),
                const SizedBox(height: 20),
                Text('Location: ${event.location}\nTime: 10:00 AM - 4:00 PM',
                    style: TextStyle(fontSize: 14, color: Colors.grey[700])),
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
