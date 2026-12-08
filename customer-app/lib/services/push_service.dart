import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'supabase_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class CustomerPushService {
  CustomerPushService._();
  static final CustomerPushService instance = CustomerPushService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  Future<void> initializeAndRegister() async {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _localNotifications.initialize(
        const InitializationSettings(android: androidInit),
      );

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      final token = await messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await CustomerSupabaseService.instance.registerPushToken(
          token: token,
          platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        );
      }

      messaging.onTokenRefresh.listen((nextToken) {
        CustomerSupabaseService.instance.registerPushToken(
          token: nextToken,
          platform: defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
        );
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final title = message.notification?.title ?? 'New Technician Bid!';
        final body = message.notification?.body ??
            'An Ustad sent a PKR quote on your repair request.';
        await _localNotifications.show(
          message.hashCode,
          title,
          body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'ustadplace_customer_bids',
              'Live Bids & Arrival Updates',
              importance: Importance.max,
              priority: Priority.high,
            ),
          ),
        );
      });
    } catch (_) {
      // Allows local dev without google-services.json yet.
    }
  }
}
