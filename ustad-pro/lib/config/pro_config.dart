class ProConfig {
  static const String appFlavor = 'pro';
  static const String bundleId = 'pk.ustadplace.pro';
  static const String deepLinkScheme = 'ustadplacepro';

  static const String supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://ioyturmuiesolchebaly.supabase.co',
  );

  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: '',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000',
  );

  static const int dispatchTurnSeconds = 10;
  static const double dispatchMaxRadiusKm = 15.0;
}
