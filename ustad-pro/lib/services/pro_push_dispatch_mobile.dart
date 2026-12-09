import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'pro_supabase_service.dart';

@pragma('vm:entry-point')
Future<void> proBackgroundPushHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  await ProPushDispatchService.showHighPriorityJobRing(message);
}

class ProPushDispatchService {
  ProPushDispatchService._();
  static final ProPushDispatchService instance = ProPushDispatchService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  final StreamController<Map<String, dynamic>> incomingRingController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Future<void> showHighPriorityJobRing(RemoteMessage message) async {
    final title = message.notification?.title ?? 'New Nearby Repair Request!';
    final body = message.notification?.body ??
        'Tap immediately to accept or send your PKR bid (10s turn).';

    await _notifications.show(
      message.hashCode,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'ustadplace_pro_ring_channel',
          'Incoming Job Ring Alerts',
          channelDescription: 'High-priority 10-second sequential dispatch alerts',
          importance: Importance.max,
          priority: Priority.max,
          fullScreenIntent: true,
          category: AndroidNotificationCategory.call,
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentSound: true,
          interruptionLevel: InterruptionLevel.timeSensitive,
        ),
      ),
    );
  }

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(proBackgroundPushHandler);

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _notifications.initialize(
        const InitializationSettings(android: androidInit),
      );

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        sound: true,
        criticalAlert: true,
      );

      final fcmToken = await messaging.getToken();
      if (fcmToken != null && fcmToken.isNotEmpty) {
        await ProSupabaseService.instance.registerPushToken(
          token: fcmToken,
          platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        );
      }

      messaging.onTokenRefresh.listen((next) {
        ProSupabaseService.instance.registerPushToken(
          token: next,
          platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        );
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage msg) async {
        await showHighPriorityJobRing(msg);
        incomingRingController.add(msg.data);
      });
    } catch (_) {
      // Allows local dev without google-services.json yet.
    }
  }
}
