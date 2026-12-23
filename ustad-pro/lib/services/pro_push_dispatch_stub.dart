import 'dart:async';
import 'package:flutter/foundation.dart';

class ProPushDispatchService {
  ProPushDispatchService._();
  static final ProPushDispatchService instance = ProPushDispatchService._();

  static bool audioUnlocked = false;

  final StreamController<Map<String, dynamic>> incomingRingController =
      StreamController<Map<String, dynamic>>.broadcast();

  static void unlockAudio() {
    audioUnlocked = true;
  }

  static Future<void> showLocalJobRing({
    required String id,
    required String title,
    required String body,
    bool isDirect = false,
  }) async {
    // Web preview fallback: triggers in-app ring banner + logs chime event.
    // Native Android/iOS NotificationChannel alerts stay in pro_push_dispatch_mobile.dart.
    debugPrint(
      'Web notification chime (${isDirect ? "direct" : "broadcast"}): $title — $body [audioUnlocked=$audioUnlocked]',
    );
  }

  Future<void> initialize() async {}
}
