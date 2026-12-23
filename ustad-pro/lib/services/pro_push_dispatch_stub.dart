import 'dart:async';

class ProPushDispatchService {
  ProPushDispatchService._();
  static final ProPushDispatchService instance = ProPushDispatchService._();

  final StreamController> incomingRingController =
      StreamController>.broadcast();

  static Future<void> showLocalJobRing({
    required String id,
    required String title,
    required String body,
    bool isDirect = false,
  }) async {}

  Future<void> initialize() async {}
}
