import 'dart:async';

class ProPushDispatchService {
  ProPushDispatchService._();
  static final ProPushDispatchService instance = ProPushDispatchService._();

  final StreamController<Map<String, dynamic>> incomingRingController =
      StreamController<Map<String, dynamic>>.broadcast();

  Future<void> initialize() async {}
}
