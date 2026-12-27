import 'package:flutter/material.dart';
import 'package:span/span.dart';

/// Complete source-backed standalone example of the actual public Bell API.
class NotificationBellExample extends StatefulWidget {
  const NotificationBellExample({super.key});
  @override
  State<NotificationBellExample> createState() => _NotificationBellExampleState();
}
class _NotificationBellExampleState extends State<NotificationBellExample> {
  int count = 2;
  String status = 'Ready';
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SpanBeUiNotificationBell(count: count, onCountChange: (value) => setState(() {
        count = value;
        status = 'Cleared';
      })),
      const SizedBox(height: 12),
      SpanBeUiButton(label: 'New notification', variant: SpanBeUiButtonVariant.outline,
        onPressed: () => setState(() { count++; status = 'Unread $count'; })),
      const SizedBox(height: 12),
      Text(status),
    ],
  );
}
