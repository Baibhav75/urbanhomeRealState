import 'package:flutter/material.dart';

class AppNotification {
  final String id;
  final String title;
  final String description;
  final DateTime timestamp;
  final String type;
  final IconData icon;
  final Color color;

  AppNotification({
    required this.id,
    required this.title,
    required this.description,
    required this.timestamp,
    required this.type,
    required this.icon,
    required this.color,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'timestamp': timestamp.toIso8601String(),
    'type': type,
  };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      timestamp: DateTime.parse(json['timestamp']),
      type: json['type'],
      icon: _getIcon(json['type']),
      color: _getColor(json['type']),
    );
  }

  static IconData _getIcon(String type) {
    switch (type) {
      case 'Booking': return Icons.book_online;
      case 'Visit': return Icons.location_on;
      case 'Commission': return Icons.attach_money;
      case 'Lead': return Icons.person_add;
      default: return Icons.notifications;
    }
  }

  static Color _getColor(String type) {
    switch (type) {
      case 'Booking': return Colors.green;
      case 'Visit': return Colors.blue;
      case 'Commission': return Colors.orange;
      case 'Lead': return Colors.purple;
      default: return Colors.grey;
    }
  }
}