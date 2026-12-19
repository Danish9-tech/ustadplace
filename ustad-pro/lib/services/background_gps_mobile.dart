import 'dart:async';
import 'dart:ui';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/pro_config.dart';

@pragma('vm:entry-point')
Future<void> onStartBackgroundGps(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  if (ProConfig.supabaseAnonKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: ProConfig.supabaseUrl,
        anonKey: ProConfig.supabaseAnonKey,
      );
    } catch (_) {}
  }

  StreamSubscription<Position>? gpsSub;

  service.on('stopService').listen((_) {
    gpsSub?.cancel();
    service.stopSelf();
  });

  const settings = LocationSettings(
    accuracy: LocationAccuracy.high,
    distanceFilter: 25,
  );

  gpsSub = Geolocator.getPositionStream(locationSettings: settings).listen(
    (Position pos) async {
      service.invoke('locationUpdate', {
        'lat': pos.latitude,
        'lng': pos.longitude,
      });

      try {
        final client = Supabase.instance.client;
        final uid = client.auth.currentUser?.id;
        if (uid != null) {
          // Offline GPS guard (PRO-03, D-007): never write location while offline
          final statusRows = await client
              .from('worker_profiles')
              .select('is_online')
              .eq('id', uid)
              .limit(1);
          final isOnline = (statusRows as List).isNotEmpty &&
              statusRows.first['is_online'] == true;
          if (!isOnline) {
            return;
          }
          await client.from('worker_profiles').update({
            'lat': pos.latitude,
            'lng': pos.longitude,
            'location': 'SRID=4326;POINT(${pos.longitude} ${pos.latitude})',
            'last_heartbeat_at': DateTime.now().toIso8601String(),
            'updated_at': DateTime.now().toIso8601String(),
          }).eq('id', uid).eq('is_online', true);
        }
      } catch (_) {}
    },
  );
}

class BackgroundGpsController {
  BackgroundGpsController._();
  static final BackgroundGpsController instance = BackgroundGpsController._();

  Future<void> configure() async {
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: onStartBackgroundGps,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'ustadplace_pro_duty',
        initialNotificationTitle: 'UstadPlace Pro · Active ON',
        initialNotificationContent:
            'Sharing live GPS to receive nearby repair alerts.',
        foregroundServiceTypes: [AndroidForegroundType.location],
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: onStartBackgroundGps,
      ),
    );
  }

  Future<void> setDutyTracking(bool activeOnline) async {
    final service = FlutterBackgroundService();
    if (activeOnline) {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      final running = await service.isRunning();
      if (!running) {
        await service.startService();
      }
    } else {
      service.invoke('stopService');
    }
  }
}
