import 'dart:convert';

import 'package:flutter/material.dart'; // ← Colors और Icons के लिए जरूरी
import 'package:shared_preferences/shared_preferences.dart';

import '/Model/app_notification.dart';
import '/service/activity_notification_helper.dart'; // HR notify के लिए
import '/service/auth_manager.dart'; // userId के लिए

class AssociateNotificationService {
  static const String _key = 'associate_activity_notifications';

  static Future<void> addActivityNotification(AppNotification notification) async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> existing = prefs.getStringList(_key) ?? [];

    // पुरानी same ID वाली notification हटाओ (duplicate avoid)
    existing.removeWhere((e) => jsonDecode(e)['id'] == notification.id);

    // नई notification सबसे ऊपर डालो
    existing.insert(0, jsonEncode(notification.toJson()));

    // maximum 50 रखो
    if (existing.length > 50) {
      existing.removeRange(50, existing.length);
    }

    await prefs.setStringList(_key, existing);

    // HR और Director को notify (optional)
    final session = await AuthManager.getCurrentSession();

    // यहाँ ध्यान दें: अगर आपका userId int है तो ठीक, अगर String (phone) है तो नीचे वाला use करें
    final int? userId = session?.userId is int ? session?.userId as int? : null;
    // या अगर userId String है तो backend में handle करो, यहाँ null भेज दो
    // final int? userId = null; // अगर backend string accept करता है तो अलग से भेजो

    await ActivityNotificationHelper.notifyHRAndDirector(
      actionType: '${notification.type.toLowerCase()}_added',
      message: notification.description,
      userId: userId,
    );
  }

  static Future<List<AppNotification>> getMyActivityNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> data = prefs.getStringList(_key) ?? [];
    return data
        .map((e) => AppNotification.fromJson(jsonDecode(e) as Map<String, dynamic>))
        .toList();
  }

  // ==================== Activity-specific shortcuts ====================

  static Future<void> addBookingNotification({
    required String plotNumber,
    required String customerName,
  }) async {
    final notif = AppNotification(
      id: 'book_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Booking',
      description: 'Plot #$plotNumber booked for $customerName',
      timestamp: DateTime.now(),
      type: 'Booking',
      icon: Icons.book_online,        // अब defined है
      color: Colors.green,            // अब defined है
    );
    await addActivityNotification(notif);
  }

  static Future<void> addVisitNotification({
    required String description,
  }) async {
    final notif = AppNotification(
      id: 'visit_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Visit',
      description: description,
      timestamp: DateTime.now(),
      type: 'Visit',
      icon: Icons.location_on,
      color: Colors.blue,
    );
    await addActivityNotification(notif);
  }

  static Future<void> addCommissionNotification({
    required String description,
  }) async {
    final notif = AppNotification(
      id: 'comm_${DateTime.now().millisecondsSinceEpoch}',
      title: 'Commission',
      description: description,
      timestamp: DateTime.now(),
      type: 'Commission',
      icon: Icons.attach_money,
      color: Colors.orange,
    );
    await addActivityNotification(notif);
  }

// यहाँ और भी activity-specific methods जोड़ सकते हो
}