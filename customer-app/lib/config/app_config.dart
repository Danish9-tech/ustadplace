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

  // 10.0.2.2 reaches localhost from Android Emulator; override for production.
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const double defaultRadarLat = 24.9180;
  static const double defaultRadarLng = 67.1245;
  static const String defaultZoneId = 'johar-7';
}
