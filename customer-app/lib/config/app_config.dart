import 'package:flutter/foundation.dart';

class AppConfig {
  static const String appFlavor = 'customer';
  static const String bundleId = 'pk.ustadplace.app';
  static const String deepLinkScheme = 'ustadplace';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ioyturmuiesolchebaly.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  // 10.0.2.2 reaches localhost only from Android Emulator; never use it on Web.
  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (kIsWeb) return '';
    return 'http://10.0.2.2:3000';
  }

  static const double defaultRadarLat = 24.9180;
  static const double defaultRadarLng = 67.1245;
  static const String defaultZoneId = 'johar-7';

  // Pilot MVP feature flags (Doc 06 §3, D-005) — default false for pilot
  static const bool enableAiPriceEstimate = bool.fromEnvironment(
    'ENABLE_AI_PRICE_ESTIMATE',
    defaultValue: false,
  );
  static const bool enableStartPin = bool.fromEnvironment(
    'ENABLE_START_PIN',
    defaultValue: false,
  );
  static const bool enableFamilySafetyCard = bool.fromEnvironment(
    'ENABLE_FAMILY_SAFETY_CARD',
    defaultValue: false,
  );
}
