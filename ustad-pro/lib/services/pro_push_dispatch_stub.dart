import 'dart:async';

class ProPushDispatchService {
  ProPushDispatchService._();
  static final ProPushDispatchService instance = ProPushDispatchService._();

  final StreamController<Map<String, dynamic>> incomingRingController =
      StreamController<Map<String, dynamic>>.broadcast();

  static Future<void> showLocalJobRing({
    required String id,
    required String title,
    required String body,
    bool isDirect = false,
  }) async {}

  Future<void> initialize() async {}
}
