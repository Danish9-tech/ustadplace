import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'pro_supabase_service.dart';

const String _ringChannelId = 'ustadplace_pro_ring_channel';

@pragma('vm:entry-point')
Future<void> proBackgroundPushHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  await ProPushDispatchService.showHighPriorityJobRing(message);
}

class ProPushDispatchService {
  ProPushDispatchService._();
  static final ProPushDispatchService instance = ProPushDispatchService._();

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();
  static bool _localInitialized = false;

  final StreamController<Map<String, dynamic>> incomingRingController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Future<void> _ensureLocalNotificationsReady() async {
    if (_localInitialized) return;
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestSoundPermission: true,
    );
    await _notifications.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
    );
    const channel = AndroidNotificationChannel(
      _ringChannelId,
      'Incoming Job Ring Alerts',
      description: 'High-priority repair & direct quote ring alerts',
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );
    final androidPlugin = _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(channel);
    await androidPlugin?.requestNotificationsPermission();
    _localInitialized = true;
  }

  static Future<void> showLocalJobRing({
    required String id,
    required String title,
    required String body,
    bool isDirect = false,
  }) async {
    try {
      await _ensureLocalNotificationsReady();
      await _notifications.show(
        id.hashCode & 0x7fffffff,
        isDirect ? 'Direct Quote Request: $title' : title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _ringChannelId,
            'Incoming Job Ring Alerts',
            channelDescription: 'High-priority repair & direct quote ring alerts',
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
    } catch (_) {}
  }

  static Future<void> showHighPriorityJobRing(RemoteMessage message) async {
    final title = message.notification?.title ?? 'New Nearby Repair Request!';
    final body = message.notification?.body ??
        'Tap to review the job request and send your quote.';
    await showLocalJobRing(
      id: message.messageId ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      body: body,
      isDirect: message.data['is_direct'] == 'true',
    );
  }

  Future<void> initialize() async {
    try {
      await _ensureLocalNotificationsReady();
    } catch (_) {}

    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(proBackgroundPushHandler);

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
      // Allows Staging/local builds without google-services.json;
      // Realtime + local notifications continue working normally.
    }
  }
}
