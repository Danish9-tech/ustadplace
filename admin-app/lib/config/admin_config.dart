class AdminTradeMeta {
  final String id;
  final String labelEn;
  final String labelUr;

  const AdminTradeMeta({
    required this.id,
    required this.labelEn,
    required this.labelUr,
  });
}

class AdminConfig {
  static const String appFlavor = 'admin';
  static const String bundleId = 'pk.ustadplace.admin';
  static const String appVersionLabel = '1.0.0 (Admin Command Suite)';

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
    defaultValue: 'http://localhost:3000',
  );

  static bool get isProduction =>
      supabaseUrl.contains('ioyturmuiesolchebaly');
  static bool get isStaging =>
      supabaseUrl.contains('ogzmrnphabkmrwoecgxt');
  static String get envLabel =>
      isProduction ? 'PRODUCTION' : (isStaging ? 'STAGING' : 'DEV');

  static const double defaultCenterLat = 24.9180;
  static const double defaultCenterLng = 67.1245;

  static const List<AdminTradeMeta> trades = [
    AdminTradeMeta(id: 'plumber', labelEn: 'Plumber', labelUr: 'پلمبر'),
    AdminTradeMeta(id: 'sanitary', labelEn: 'Sanitary', labelUr: 'سینیٹری'),
    AdminTradeMeta(id: 'carpenter', labelEn: 'Carpenter', labelUr: 'کارپینٹر'),
    AdminTradeMeta(id: 'electrician', labelEn: 'Electrician', labelUr: 'الیکٹریشن'),
    AdminTradeMeta(id: 'painter', labelEn: 'Painter', labelUr: 'پینٹر'),
    AdminTradeMeta(id: 'ac_tech', labelEn: 'AC Technician', labelUr: 'اے سی ٹیکنیشن'),
  ];

  static String tradeLabel(String tradeId) {
    for (final t in trades) {
      if (t.id == tradeId) return t.labelEn;
    }
    return tradeId;
  }
}
