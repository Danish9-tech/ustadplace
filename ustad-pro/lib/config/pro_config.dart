import 'package:flutter/foundation.dart';

class ProZoneSeed {
  final String id;
  final String nameEn;
  final String nameUr;
  final double lat;
  final double lng;
  final double surgeMultiplier;
  final int activeDemand;

  const ProZoneSeed({
    required this.id,
    required this.nameEn,
    required this.nameUr,
    required this.lat,
    required this.lng,
    this.surgeMultiplier = 1.0,
    this.activeDemand = 3,
  });
}

class ProTradeMeta {
  final String id;
  final String labelEn;
  final String labelUr;
  final int avgRatePkr;

  const ProTradeMeta({
    required this.id,
    required this.labelEn,
    required this.labelUr,
    required this.avgRatePkr,
  });
}

class ProConfig {
  static const String appFlavor = 'pro';
  static const String bundleId = 'pk.ustadplace.pro';
  static const String deepLinkScheme = 'ustadplacepro';
  static const String appVersionLabel = '2.0.0 (Yango-Inspired Pro)';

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

  static String get apiBaseUrl {
    if (_envApiBaseUrl.isNotEmpty) return _envApiBaseUrl;
    if (kIsWeb) return '';
    return 'http://10.0.2.2:3000';
  }

  static const int dispatchTurnSeconds = 10;
  static const double dispatchMaxRadiusKm = 15.0;
  static const String nayapayNumber = '03362377416';
  static const String supportWhatsAppNumber = '923362377416';

  // Pilot MVP feature flags (Doc 06 §3, D-005) — default false for pilot
  static const bool enablePaidPasses = bool.fromEnvironment(
    'ENABLE_PAID_PASSES',
    defaultValue: false,
  );
  static const bool enableStartPin = bool.fromEnvironment(
    'ENABLE_START_PIN',
    defaultValue: false,
  );

  static const List<ProTradeMeta> trades = [
    ProTradeMeta(
      id: 'plumber',
      labelEn: 'Plumber',
      labelUr: 'پلمبر',
      avgRatePkr: 800,
    ),
    ProTradeMeta(
      id: 'sanitary',
      labelEn: 'Sanitary',
      labelUr: 'سینیٹری',
      avgRatePkr: 1000,
    ),
    ProTradeMeta(
      id: 'carpenter',
      labelEn: 'Carpenter',
      labelUr: 'کارپینٹر',
      avgRatePkr: 1200,
    ),
    ProTradeMeta(
      id: 'electrician',
      labelEn: 'Electrician',
      labelUr: 'الیکٹریشن',
      avgRatePkr: 700,
    ),
    ProTradeMeta(
      id: 'ac_tech',
      labelEn: 'AC Tech',
      labelUr: 'اے سی ٹیکنیشن',
      avgRatePkr: 1500,
    ),
    ProTradeMeta(
      id: 'painter',
      labelEn: 'Painter',
      labelUr: 'پینٹر',
      avgRatePkr: 1400,
    ),
  ];

  static const List<ProZoneSeed> pilotZones = [
    ProZoneSeed(
      id: 'johar-7',
      nameEn: 'Pilot Sector A · Block 7',
      nameUr: 'پائلٹ سیکٹر A · بلاک 7',
      lat: 24.9225,
      lng: 67.1294,
      surgeMultiplier: 1.2,
      activeDemand: 6,
    ),
    ProZoneSeed(
      id: 'johar-13',
      nameEn: 'Pilot Sector B · Block 13',
      nameUr: 'پائلٹ سیکٹر B · بلاک 13',
      lat: 24.9148,
      lng: 67.1245,
      surgeMultiplier: 1.0,
      activeDemand: 4,
    ),
    ProZoneSeed(
      id: 'johar-1',
      nameEn: 'Pilot Sector C · Block 1',
      nameUr: 'پائلٹ سیکٹر C · بلاک 1',
      lat: 24.9292,
      lng: 67.1145,
      surgeMultiplier: 1.15,
      activeDemand: 5,
    ),
    ProZoneSeed(
      id: 'johar-15',
      nameEn: 'Pilot Sector D · Block 15',
      nameUr: 'پائلٹ سیکٹر D · بلاک 15',
      lat: 24.9135,
      lng: 67.1165,
      surgeMultiplier: 1.0,
      activeDemand: 3,
    ),
  ];

  static ProTradeMeta tradeMeta(String tradeId) {
    return trades.firstWhere(
      (t) => t.id == tradeId,
      orElse: () => trades.first,
    );
  }
}
