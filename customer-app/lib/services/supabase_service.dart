import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/app_config.dart';
import '../models/marketplace_models.dart';

class AiJobAnalysis {
  final String transcript;
  final String titleEn;
  final String titleUr;
  final TradeCategory trade;
  final String urgency;
  final int minPkr;
  final int maxPkr;
  final int suggestedPkr;

  const AiJobAnalysis({
    required this.transcript,
    required this.titleEn,
    required this.titleUr,
    required this.trade,
    required this.urgency,
    required this.minPkr,
    required this.maxPkr,
    required this.suggestedPkr,
  });
}

class CustomerAuthResult {
  final bool ok;
  final String? error;
  const CustomerAuthResult({required this.ok, this.error});
}

String _friendlyCustomerAuthError(Object error, {bool isSignUp = false}) {
  debugPrint('CustomerAuth error: $error');
  if (error is PostgrestException) {
    final msg = error.message.toLowerCase();
    if (error.code == '23505' ||
        msg.contains('profiles_phone_key') ||
        (msg.contains('duplicate key') && msg.contains('phone'))) {
      return 'This mobile number is already registered to another account. Try signing in or use a different number.';
    }
    if (msg.contains('duplicate key') || msg.contains('unique')) {
      return 'An account with this information already exists. Try signing in.';
    }
    return error.message;
  }
  if (error is AuthException) {
    final msg = error.message.toLowerCase();
    final status = error.statusCode;
    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid email or password')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (msg.contains('already registered') ||
        msg.contains('already exists') ||
        msg.contains('user already')) {
      return 'An account with this email already exists. Try signing in.';
    }
    if (msg.contains('weak password') ||
        msg.contains('password should be at least')) {
      return 'Please choose a stronger password (at least 6 characters).';
    }
    if (msg.contains('email not confirmed')) {
      return 'Please confirm your email address before signing in.';
    }
    if (msg.contains('token has expired') ||
        msg.contains('invalid token') ||
        msg.contains('otp')) {
      return 'Invalid or expired verification code. Please request a new one.';
    }
    if (msg.contains('too many requests') ||
        status == '429' ||
        msg.contains('rate limit') ||
        msg.contains('too many')) {
      return 'Too many attempts. Please wait a few minutes and try again.';
    }
    if (status == '401' || msg.contains('invalid api key')) {
      return isSignUp
          ? 'Sign-up service is temporarily unavailable. Please try again later.'
          : 'Sign-in service is temporarily unavailable. Please try again later.';
    }
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('connection')) {
      return 'Unable to connect. Check your internet and try again.';
    }
    if (msg.contains('duplicate key') ||
        msg.contains('unique_violation') ||
        msg.contains('profiles_phone_key')) {
      return msg.contains('phone')
          ? 'This mobile number is already registered to another account. Try signing in or use a different number.'
          : 'An account with this email already exists. Try signing in.';
    }
    if (msg.contains('unsupported phone provider')) {
      return 'SMS sign-in is temporarily unavailable. Please use the Email tab instead.';
    }
    if (msg.contains('database error saving new user') ||
        msg.contains('unexpected_failure')) {
      return 'This mobile number or email may already be registered. Try signing in or use a different number.';
    }
    if (msg.startsWith('{') || msg.contains('"code":')) {
      return isSignUp
          ? 'Could not complete sign-up. Please try again.'
          : 'Could not complete sign-in. Please try again.';
    }
    return error.message;
  }
  final raw = error.toString().toLowerCase();
  if (raw.contains('23505') || raw.contains('profiles_phone_key')) {
    return 'This mobile number is already registered to another account. Try signing in or use a different number.';
  }
  if (raw.contains('socketexception') ||
      raw.contains('timeout') ||
      raw.contains('network')) {
    return 'Unable to connect. Check your internet and try again.';
  }
  return isSignUp
      ? 'Could not complete sign-up. Please try again.'
      : 'Could not complete sign-in. Please try again.';
}

class CustomerBlockedException implements Exception {
  final String reason;
  const CustomerBlockedException(this.reason);

  @override
  String toString() => reason;
}

class AssignedWorkerContact {
  final String workerId;
  final String fullName;
  final String phone;

  const AssignedWorkerContact({
    required this.workerId,
    required this.fullName,
    required this.phone,
  });
}

class CustomerSupabaseService extends ChangeNotifier {
  CustomerSupabaseService._();
  static final CustomerSupabaseService instance = CustomerSupabaseService._();

  final Map<String, StreamController<List<JobBid>>> _demoBidStreams = {};
  final Map<String, List<JobBid>> _demoBidsByJob = {};
  final Map<String, StreamController<List<JobQuotation>>> _demoQuoteStreams = {};
  final Map<String, List<JobQuotation>> _demoQuotesByJob = {};
  final Map<String, List<ChatThread>> _demoThreadsByJob = {};
  final Map<String, StreamController<List<ChatMessage>>> _demoMsgStreams = {};
  final Map<String, List<ChatMessage>> _demoMsgsByThread = {};
  final List<JobRequest> _demoJobs = [];
  bool _demoMode = false;

  bool get isDemoMode => _demoMode;
  bool get isSupabaseConfigured => AppConfig.supabaseAnonKey.isNotEmpty;

  static const List<NeighborhoodZone> _fallbackZones = [
    NeighborhoodZone(
      id: 'johar-7',
      nameEn: 'Pilot Sector A · Block 7',
      nameUr: 'پائلٹ سیکٹر A · بلاک 7',
      lat: 24.9225,
      lng: 67.1294,
    ),
    NeighborhoodZone(
      id: 'johar-13',
      nameEn: 'Pilot Sector B · Block 13',
      nameUr: 'پائلٹ سیکٹر B · بلاک 13',
      lat: 24.9148,
      lng: 67.1245,
    ),
    NeighborhoodZone(
      id: 'johar-1',
      nameEn: 'Pilot Sector C · Block 1',
      nameUr: 'پائلٹ سیکٹر C · بلاک 1',
      lat: 24.9292,
      lng: 67.1145,
    ),
    NeighborhoodZone(
      id: 'johar-15',
      nameEn: 'Pilot Sector D · Block 15',
      nameUr: 'پائلٹ سیکٹر D · بلاک 15',
      lat: 24.9135,
      lng: 67.1165,
    ),
  ];

  static const List<WorkerProfile> _fallbackWorkers = [
    WorkerProfile(
      id: 'demo-wrk-1',
      fullName: 'Ansar Ahmed',
      fullNameUr: 'انصار احمد',
      phone: '+92 336-2377416',
      trade: TradeCategory.electrician,
      experienceYears: 6,
      kycStatus: 'verified',
      isOnline: true,
      isBusy: false,
      rating: 4.9,
      reviewCount: 42,
      completedJobs: 64,
      startingRatePkr: 700,
      neighborhoodId: 'johar-7',
      lat: 24.9238,
      lng: 67.1304,
      bioEn: 'UPS inverter, breaker board & AC socket wiring specialist.',
    ),
    WorkerProfile(
      id: 'demo-wrk-2',
      fullName: 'Tariq Mahmood',
      fullNameUr: 'طارق محمود',
      phone: '+92 300-8219402',
      trade: TradeCategory.plumber,
      experienceYears: 8,
      kycStatus: 'verified',
      isOnline: true,
      isBusy: false,
      rating: 4.8,
      reviewCount: 31,
      completedJobs: 51,
      startingRatePkr: 800,
      neighborhoodId: 'johar-7',
      lat: 24.9208,
      lng: 67.1272,
      bioEn: 'Motor pump, concealed pipe leakage & geyser installation.',
    ),
    WorkerProfile(
      id: 'demo-wrk-3',
      fullName: 'Salman Khan',
      fullNameUr: 'سلمان خان',
      phone: '+92 321-2948112',
      trade: TradeCategory.acTech,
      experienceYears: 7,
      kycStatus: 'verified',
      isOnline: true,
      isBusy: false,
      rating: 4.9,
      reviewCount: 28,
      completedJobs: 39,
      startingRatePkr: 1500,
      neighborhoodId: 'johar-13',
      lat: 24.9162,
      lng: 67.1258,
      bioEn: 'DC inverter split AC master service, PCB & gas refill.',
    ),
    WorkerProfile(
      id: 'demo-wrk-4',
      fullName: 'Farhan Ali',
      fullNameUr: 'فرحان علی',
      phone: '+92 333-4190221',
      trade: TradeCategory.carpenter,
      experienceYears: 9,
      kycStatus: 'verified',
      isOnline: true,
      isBusy: false,
      rating: 4.7,
      reviewCount: 19,
      completedJobs: 27,
      startingRatePkr: 1100,
      neighborhoodId: 'johar-1',
      lat: 24.9285,
      lng: 67.1160,
      bioEn: 'Door locks, wardrobe hinges, kitchen cabinets & polish.',
    ),
  ];

  SupabaseClient? get _client {
    if (AppConfig.supabaseAnonKey.isEmpty) return null;
    return Supabase.instance.client;
  }

  String? get currentUserId =>
      _demoMode ? 'demo-customer' : _client?.auth.currentUser?.id;

  String? get currentUserEmail =>
      _demoMode ? 'preview@ustadplace.pk' : _client?.auth.currentUser?.email;

  String get currentUserName {
    if (_demoMode) return 'Preview Homeowner';
    final meta = _client?.auth.currentUser?.userMetadata?['full_name']
        ?.toString()
        .trim();
    if (meta != null && meta.isNotEmpty) return meta;
    final phone = _client?.auth.currentUser?.phone?.trim();
    if (phone != null && phone.isNotEmpty) return phone;
    return currentUserEmail ?? 'Homeowner';
  }

  bool get hasActiveSession =>
      _demoMode || (_client?.auth.currentUser != null);

  bool get _isSandbox => _demoMode || _client == null || currentUserId == null;

  static String? toE164Pakistan(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.startsWith('+923') && cleaned.length == 13) return cleaned;
    if (cleaned.startsWith('923') && cleaned.length == 12) return '+$cleaned';
    if (cleaned.startsWith('03') && cleaned.length == 11) {
      return '+92${cleaned.substring(1)}';
    }
    if (cleaned.startsWith('3') && cleaned.length == 10) return '+92$cleaned';
    return null;
  }

  Future<void> initialize() async {
    if (AppConfig.supabaseAnonKey.isEmpty) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  void enterDemoSandbox() {
    _demoMode = true;
    notifyListeners();
  }

  Future<void> signOut() async {
    if (!_demoMode && _client != null) {
      await _client!.auth.signOut();
    }
    _demoMode = false;
    notifyListeners();
  }

  Future<CustomerAuthResult> sendPhoneOtp({
    required String rawPhone,
    String? fullName,
  }) async {
    final e164 = toE164Pakistan(rawPhone);
    if (e164 == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Enter a valid Pakistani number (+92 3XX-XXXXXXX or 03XX-XXXXXXX).',
      );
    }
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      await db.auth.signInWithOtp(
        phone: e164,
        shouldCreateUser: true,
        data: {
          if (fullName != null && fullName.trim().isNotEmpty)
            'full_name': fullName.trim(),
          'requested_role': 'customer',
        },
      );
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: _friendlyCustomerAuthError(e));
    }
  }

  Future<CustomerAuthResult> verifyPhoneOtp({
    required String rawPhone,
    required String token,
    String? fullName,
  }) async {
    final e164 = toE164Pakistan(rawPhone);
    if (e164 == null) {
      return const CustomerAuthResult(ok: false, error: 'Invalid phone number.');
    }
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      final res = await db.auth.verifyOTP(
        phone: e164,
        token: token.trim(),
        type: OtpType.sms,
      );
      final user = res.user;
      if (user == null) {
        return const CustomerAuthResult(ok: false, error: 'OTP verification failed.');
      }
      _demoMode = false;
      await _ensureCustomerProfile(
        uid: user.id,
        fullName: fullName,
        phone: e164,
      );
      notifyListeners();
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: _friendlyCustomerAuthError(e));
    }
  }

  Future<CustomerAuthResult> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      final res = await db.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (res.user == null) {
        return const CustomerAuthResult(ok: false, error: 'Invalid credentials.');
      }
      _demoMode = false;
      await _ensureCustomerProfile(uid: res.user!.id);
      notifyListeners();
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: _friendlyCustomerAuthError(e));
    }
  }

  Future<CustomerAuthResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    String? phone,
  }) async {
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      final normalizedPhone =
          (phone != null && phone.trim().isNotEmpty)
              ? (toE164Pakistan(phone) ?? phone.trim())
              : null;
      final res = await db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          if (normalizedPhone != null) 'phone': normalizedPhone,
          'requested_role': 'customer',
        },
      );
      if (res.user == null) {
        return const CustomerAuthResult(ok: false, error: 'Sign up failed.');
      }
      if (res.session != null) {
        await _ensureCustomerProfile(
          uid: res.user!.id,
          fullName: fullName,
          phone: normalizedPhone,
        );
      }
      _demoMode = false;
      notifyListeners();
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: _friendlyCustomerAuthError(e, isSignUp: true));
    }
  }

  Future<void> _ensureCustomerProfile({
    required String uid,
    String? fullName,
    String? phone,
  }) async {
    final db = _client;
    if (db == null) return;
    final existing =
        await db.from('profiles').select('id').eq('id', uid).limit(1);
    if (existing.isEmpty) {
      final metaName =
          db.auth.currentUser?.userMetadata?['full_name']?.toString().trim();
      final resolvedName = (fullName != null && fullName.trim().isNotEmpty)
          ? fullName.trim()
          : (metaName != null && metaName.isNotEmpty
              ? metaName
              : 'UstadPlace Customer');
      final authPhone = db.auth.currentUser?.phone?.trim();
      final resolvedPhone = (phone != null && phone.trim().isNotEmpty)
          ? phone.trim()
          : (authPhone != null && authPhone.isNotEmpty
              ? authPhone
              : 'cust-${uid.substring(0, 8)}');
      try {
        await db.from('profiles').insert({
          'id': uid,
          'full_name': resolvedName,
          'phone': resolvedPhone,
          'role': 'customer',
        });
      } catch (_) {
        await db.from('profiles').insert({
          'id': uid,
          'full_name': resolvedName,
          'phone': 'cust-${uid.substring(0, 8)}',
          'role': 'customer',
        });
      }
    }
  }

  Future<CustomerProfileInfo?> fetchMyCustomerProfile() async {
    if (_isSandbox) {
      return const CustomerProfileInfo(
        id: 'demo-customer',
        fullName: 'Preview Homeowner',
        phone: '+92 300-0000000',
      );
    }
    final db = _client!;
    final uid = currentUserId!;
    try {
      List<dynamic> rows;
      try {
        rows = await db
            .from('profiles')
            .select('id, full_name, phone, home_address, is_blocked, blocked_reason')
            .eq('id', uid)
            .limit(1);
      } catch (_) {
        rows = await db
            .from('profiles')
            .select('id, full_name, phone, is_blocked, blocked_reason')
            .eq('id', uid)
            .limit(1);
      }
      if (rows.isEmpty) return null;
      final row = rows.first as Map<String, dynamic>;
      return CustomerProfileInfo(
        id: row['id'].toString(),
        fullName: (row['full_name'] ?? currentUserName).toString(),
        phone: (row['phone'] ?? '').toString(),
        homeAddress: (row['home_address'] ?? '').toString(),
        isBlocked: row['is_blocked'] == true,
        blockedReason: row['blocked_reason']?.toString(),
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> updateMyCustomerProfile({
    required String fullName,
    String? homeAddress,
  }) async {
    final trimmedName = fullName.trim();
    final trimmedAddress = homeAddress?.trim();
    if (trimmedName.isEmpty) return false;
    if (_isSandbox) return true;
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return false;
    try {
      final patch = <String, dynamic>{'full_name': trimmedName};
      if (trimmedAddress != null) {
        patch['home_address'] = trimmedAddress;
      }
      await db.from('profiles').update(patch).eq('id', uid);
      try {
        await db.auth.updateUser(
          UserAttributes(data: {
            'full_name': trimmedName,
            if (trimmedAddress != null) 'home_address': trimmedAddress,
          }),
        );
      } catch (_) {}
      return true;
    } catch (_) {
      return updateMyCustomerName(trimmedName);
    }
  }

  Future<bool> updateMyCustomerName(String fullName) async {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return false;
    if (_isSandbox) return true;
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return false;
    try {
      await db
          .from('profiles')
          .update({'full_name': trimmed})
          .eq('id', uid);
      try {
        await db.auth.updateUser(
          UserAttributes(data: {'full_name': trimmed}),
        );
      } catch (_) {}
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<NeighborhoodZone>> fetchZones() async {
    final db = _client;
    if (db == null) return _fallbackZones;
    try {
      final rows = await db
          .from('neighborhood_zones')
          .select('id, name_en, name_ur, lat, lng')
          .eq('is_active', true)
          .order('id');
      final mapped = rows.map(NeighborhoodZone.fromJson).toList();
      return mapped.isEmpty ? _fallbackZones : mapped;
    } catch (_) {
      return _fallbackZones;
    }
  }

  Future<List<WorkerProfile>> fetchVerifiedWorkers({String? trade}) async {
    if (_demoMode || _client == null) {
      if (trade == null || trade.isEmpty) return _fallbackWorkers;
      return _fallbackWorkers.where((w) => w.trade.dbValue == trade).toList();
    }
    try {
      final raw = await _client!.rpc(
        'get_online_public_workers',
        params: {
          'p_trade': (trade != null && trade.isNotEmpty) ? trade : null,
        },
      );
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map(
            (item) => WorkerProfile.fromJson({
              ...Map<String, dynamic>.from(item),
              'kyc_status': 'verified',
            }),
          )
          .toList();
    } catch (_) {
      return _demoMode ? _fallbackWorkers : const [];
    }
  }

  Future<List<JobRequest>> fetchMyJobs() async {
    if (_isSandbox) {
      return List.unmodifiable(
        _demoJobs.where((j) => j.status != 'cancelled').toList().reversed,
      );
    }
    final db = _client!;
    final uid = currentUserId!;
    try {
      final rows = await db
          .from('job_requests')
          .select('*')
          .eq('customer_id', uid)
          .neq('status', 'cancelled')
          .order('created_at', ascending: false)
          .limit(30);
      return rows.map(JobRequest.fromJson).toList();
    } catch (_) {
      return const [];
    }
  }

  Stream<JobRequest?> watchJob(String jobId) {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      final match = _demoJobs.where((j) => j.id == jobId).toList();
      return Stream.value(match.isEmpty ? null : match.first);
    }
    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('job_requests')
        .stream(primaryKey: ['id'])
        .eq('id', jobId)
        .map((rows) => rows.isEmpty ? null : JobRequest.fromJson(rows.first));
  }

  Future<CustomerAuthResult> cancelJob(String jobId) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      _demoJobs.removeWhere((j) => j.id == jobId);
      notifyListeners();
      return const CustomerAuthResult(ok: true);
    }
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(ok: false, error: 'Not signed in.');
    }
    try {
      await db
          .from('job_requests')
          .update({'status': 'cancelled'}).eq('id', jobId);
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: e.toString());
    }
  }

  Future<AssignedWorkerContact?> fetchAssignedWorkerContact(String jobId) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return const AssignedWorkerContact(
        workerId: 'demo-wrk-1',
        fullName: 'Ansar Ahmed',
        phone: '+92 336-2377416',
      );
    }
    final db = _client;
    if (db == null) return null;
    try {
      final rows = await db.rpc(
        'get_assigned_worker_contact',
        params: {'p_job_id': jobId},
      );
      if (rows is List && rows.isNotEmpty) {
        final row = rows.first as Map<String, dynamic>;
        return AssignedWorkerContact(
          workerId: (row['worker_id'] ?? '').toString(),
          fullName: (row['full_name'] ?? 'Assigned Ustad').toString(),
          phone: (row['phone'] ?? '').toString(),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> registerPushToken({
    required String token,
    required String platform,
  }) async {
    final db = _client;
    final uid = _client?.auth.currentUser?.id;
    if (db == null || uid == null) return;
    await db.from('device_push_tokens').upsert(
      {
        'user_id': uid,
        'app_flavor': AppConfig.appFlavor,
        'platform': platform,
        'fcm_token': token,
        'is_active': true,
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_id,fcm_token',
    );
  }

  Future<AiJobAnalysis> analyzeJobWithGemini({
    String? text,
    String? audioBase64,
    String? audioMimeType,
    String? neighborhood,
  }) async {
    try {
      final headers = <String, String>{'Content-Type': 'application/json'};
      final token = _client?.auth.currentSession?.accessToken;
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }

      final response = await http
          .post(
            Uri.parse('${AppConfig.apiBaseUrl}/api/analyze-job'),
            headers: headers,
            body: jsonEncode({
              if (text != null && text.isNotEmpty) 'text': text,
              if (audioBase64 != null && audioBase64.isNotEmpty)
                'audioBase64': audioBase64,
              if (audioMimeType != null) 'audioMimeType': audioMimeType,
              if (neighborhood != null) 'neighborhood': neighborhood,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode < 400) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return AiJobAnalysis(
          transcript: (data['transcript'] ?? '').toString(),
          titleEn: (data['titleEn'] ?? 'Home Repair').toString(),
          titleUr: (data['titleUr'] ?? 'گھریلو مرمت').toString(),
          trade: TradeCategory.fromDb(data['trade']?.toString()),
          urgency: (data['urgency'] ?? 'same_day').toString(),
          minPkr: (data['estimatedMinPkr'] as num?)?.toInt() ?? 800,
          maxPkr: (data['estimatedMaxPkr'] as num?)?.toInt() ?? 1600,
          suggestedPkr: (data['suggestedOfferPkr'] as num?)?.toInt() ?? 1200,
        );
      }
    } catch (_) {}

    final lower = (text ?? '').toLowerCase();
    TradeCategory guessed = TradeCategory.plumber;
    int minPkr = 800;
    int maxPkr = 1500;
    if (lower.contains('ac') || lower.contains('cool') || lower.contains('gas')) {
      guessed = TradeCategory.acTech;
      minPkr = 1400;
      maxPkr = 2600;
    } else if (lower.contains('ups') ||
        lower.contains('wire') ||
        lower.contains('switch') ||
        lower.contains('fan')) {
      guessed = TradeCategory.electrician;
      minPkr = 700;
      maxPkr = 1400;
    } else if (lower.contains('door') ||
        lower.contains('lock') ||
        lower.contains('wood')) {
      guessed = TradeCategory.carpenter;
      minPkr = 900;
      maxPkr = 1800;
    } else if (lower.contains('paint') || lower.contains('wall')) {
      guessed = TradeCategory.painter;
      minPkr = 1500;
      maxPkr = 3200;
    }

    return AiJobAnalysis(
      transcript: (text ?? '').trim().isNotEmpty
          ? text!.trim()
          : 'Kitchen sink pipe leaking under cabinet',
      titleEn: '${guessed.labelEn} Inspection & Repair',
      titleUr: '${guessed.labelUr} مرمت اور معائنہ',
      trade: guessed,
      urgency: 'same_day',
      minPkr: minPkr,
      maxPkr: maxPkr,
      suggestedPkr: ((minPkr + maxPkr) / 2).round(),
    );
  }

  Future<String?> uploadJobMediaBytes({
    required String folder,
    required String filename,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (_isSandbox) return 'demo://job-media/$folder/$filename';
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return null;
    final objectPath = '$uid/$folder/$filename';
    await db.storage.from('job-media').uploadBinary(
          objectPath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );
    return 'storage://job-media/$objectPath';
  }

  Future<String?> resolveJobMediaUrl(String? rawUrl) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final clean = rawUrl.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    if (clean.startsWith('demo://') || _isSandbox) return null;
    final db = _client;
    if (db == null) return null;

    String objectPath = clean;
    if (clean.startsWith('storage://job-media/')) {
      objectPath = clean.substring('storage://job-media/'.length);
    } else if (clean.startsWith('job-media/')) {
      objectPath = clean.substring('job-media/'.length);
    }
    try {
      return await db.storage.from('job-media').createSignedUrl(objectPath, 300);
    } catch (_) {
      return null;
    }
  }

  Future<JobRequest?> createJobRequest({
    required TradeCategory trade,
    required String titleEn,
    required String titleUr,
    required String description,
    required String neighborhoodId,
    required double lat,
    required double lng,
    required String addressNote,
    int? offerPricePkr,
    String? directWorkerId,
    String? voiceNoteUrl,
    List<String> photoUrls = const [],
    bool zeroOnlineFlagged = false,
  }) async {
    if (_isSandbox) {
      final jobId = 'demo-job-${DateTime.now().millisecondsSinceEpoch}';
      final job = JobRequest(
        id: jobId,
        customerId: 'demo-customer',
        customerName: 'Preview Homeowner',
        trade: trade,
        titleEn: titleEn,
        titleUr: titleUr,
        description: description,
        urgency: 'same_day',
        neighborhoodId: neighborhoodId,
        lat: lat,
        lng: lng,
        offerPricePkr: offerPricePkr,
        status: 'open',
        voiceNoteUrl: voiceNoteUrl,
        photoUrls: photoUrls,
        zeroOnlineFlagged: zeroOnlineFlagged,
        createdAt: DateTime.now(),
      );
      _demoJobs.add(job);
      _demoBidsByJob[jobId] = [];
      _demoQuotesByJob[jobId] = [];
      final ctrl =
          _demoBidStreams[jobId] ??= StreamController<List<JobBid>>.broadcast();
      final qCtrl = _demoQuoteStreams[jobId] ??=
          StreamController<List<JobQuotation>>.broadcast();
      Timer(const Duration(milliseconds: 1400), () {
        if (ctrl.isClosed) return;
        final base = offerPricePkr ?? 1200;
        _demoBidsByJob[jobId] = [
          JobBid(
            id: 'bid-demo-1',
            jobId: jobId,
            workerId: directWorkerId ?? 'demo-wrk-1',
            amountPkr: base,
            etaMinutes: 12,
            note: 'CNIC-verified ${trade.labelEn} nearby with full toolkit.',
            status: 'pending',
          ),
          JobBid(
            id: 'bid-demo-2',
            jobId: jobId,
            workerId: 'demo-wrk-2',
            amountPkr: base + 200,
            etaMinutes: 18,
            note: 'Includes 7-day workmanship warranty.',
            status: 'pending',
          ),
        ];
        ctrl.add(List.unmodifiable(_demoBidsByJob[jobId]!));
        if (!qCtrl.isClosed) {
          _demoQuotesByJob[jobId] = [
            JobQuotation(
              id: 'quote-demo-1',
              jobId: jobId,
              technicianId: directWorkerId ?? 'demo-wrk-1',
              laborPkr: (base * 0.7).round(),
              partsPkr: (base * 0.3).round(),
              additionalPkr: 0,
              totalPkr: base,
              workScope: 'Inspect, repair & test ${trade.labelEn} issue',
              warrantyTerms: '7 days workmanship warranty',
              status: 'pending',
              technicianName: 'Ansar Ahmed',
              technicianRating: 4.9,
              technicianCompletedJobs: 64,
              createdAt: DateTime.now(),
            ),
          ];
          qCtrl.add(List.unmodifiable(_demoQuotesByJob[jobId]!));
        }
      });
      return job;
    }

    final db = _client!;
    final uid = currentUserId!;
    final myProfile = await fetchMyCustomerProfile();
    if (myProfile?.isBlocked == true) {
      throw CustomerBlockedException(
        myProfile?.blockedReason?.isNotEmpty == true
            ? 'Account blocked: ${myProfile!.blockedReason}'
            : 'Your customer account has been restricted by UstadPlace Support.',
      );
    }

    await _ensureCustomerProfile(uid: uid);

    final inserted = await db
        .from('job_requests')
        .insert({
          'customer_id': uid,
          'customer_name': myProfile?.fullName ?? currentUserName,
          'customer_phone':
              (myProfile?.phone.isNotEmpty == true)
                  ? myProfile!.phone
                  : (_client?.auth.currentUser?.phone ?? '+92 300-0000000'),
          'trade': trade.dbValue,
          'title_en': titleEn,
          'title_ur': titleUr,
          'description': description,
          'urgency': 'same_day',
          'neighborhood_id': neighborhoodId,
          'address_note': addressNote,
          'lat': lat,
          'lng': lng,
          'location': 'SRID=4326;POINT($lng $lat)',
          'offer_price_pkr': offerPricePkr,
          'direct_worker_id': directWorkerId,
          if (voiceNoteUrl != null && voiceNoteUrl.isNotEmpty)
            'voice_note_url': voiceNoteUrl,
          if (photoUrls.isNotEmpty) 'photo_urls': photoUrls,
          'zero_online_flagged': zeroOnlineFlagged,
          'status': 'open',
        })
        .select('*')
        .single();

    final job = JobRequest.fromJson(inserted);

    final token = _client?.auth.currentSession?.accessToken;
    final apiBase = AppConfig.apiBaseUrl;
    if (apiBase.isNotEmpty) {
      unawaited(
        http
            .post(
              Uri.parse('$apiBase/api/dispatch/trigger'),
              headers: {
                'Content-Type': 'application/json',
                if (token != null) 'Authorization': 'Bearer $token',
              },
              body: jsonEncode({
                'jobId': job.id,
                'trade': trade.dbValue,
                'lat': lat,
                'lng': lng,
                'offerPricePkr': offerPricePkr,
              }),
            )
            .timeout(const Duration(seconds: 5))
            .catchError((_) => http.Response('', 504)),
      );
    }

    return job;
  }

  Future<CustomerAuthResult> cancelOrDeleteQuotation({
    required String quotationId,
    required String action, // 'cancel' | 'delete'
    String? reason,
  }) async {
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      await db.rpc('cancel_or_delete_quotation', params: {
        'p_quotation_id': quotationId,
        'p_action': action,
        if (reason != null && reason.trim().isNotEmpty)
          'p_reason': reason.trim(),
      });
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      debugPrint('cancelOrDeleteQuotation error: $e');
      return const CustomerAuthResult(
        ok: false,
        error: 'Could not update this quote. Please try again.',
      );
    }
  }

  Future<CustomerAuthResult> cancelOrDeleteBid({
    required String bidId,
    required String action, // 'cancel' | 'delete'
    String? reason,
  }) async {
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      await db.rpc('cancel_or_delete_job_bid', params: {
        'p_bid_id': bidId,
        'p_action': action,
        if (reason != null && reason.trim().isNotEmpty)
          'p_reason': reason.trim(),
      });
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      debugPrint('cancelOrDeleteBid error: $e');
      return const CustomerAuthResult(
        ok: false,
        error: 'Could not update this quote. Please try again.',
      );
    }
  }

  Future<List<Map<String, dynamic>>> fetchQuoteHistory() async {
    final db = _client;
    if (db == null) return const [];
    try {
      final rows = await db.rpc('get_quote_history');
      if (rows is List) {
        return rows
            .whereType<Map>()
            .map((r) => Map<String, dynamic>.from(r))
            .toList();
      }
      return const [];
    } catch (e) {
      debugPrint('fetchQuoteHistory error: $e');
      return const [];
    }
  }

  Stream<List<JobBid>> watchJobBids(String jobId) {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      final ctrl =
          _demoBidStreams[jobId] ??= StreamController<List<JobBid>>.broadcast();
      final existing = _demoBidsByJob[jobId];
      if (existing != null && existing.isNotEmpty) {
        Future.microtask(() {
          if (!ctrl.isClosed) ctrl.add(List.unmodifiable(existing));
        });
      }
      return ctrl.stream;
    }

    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('job_bids')
        .stream(primaryKey: ['id'])
        .eq('job_id', jobId)
        .map((rows) => rows.map(JobBid.fromJson).toList());
  }

  Future<String?> acceptBid({
    required String jobId,
    required String bidId,
  }) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return '4829';
    }
    final db = _client;
    if (db == null) return null;
    final res = await db.rpc('accept_worker_bid', params: {
      'p_job_id': jobId,
      'p_bid_id': bidId,
    });
    if (res is Map && res['start_pin'] != null) {
      return res['start_pin'].toString();
    }
    return null;
  }

  Future<void> declineBid(String bidId) async {
    if (bidId.startsWith('bid-demo-') || _isSandbox) {
      for (final entry in _demoBidsByJob.entries) {
        entry.value.removeWhere((b) => b.id == bidId);
        final ctrl = _demoBidStreams[entry.key];
        if (ctrl != null && !ctrl.isClosed) {
          ctrl.add(List.unmodifiable(entry.value));
        }
      }
      return;
    }
    final db = _client;
    if (db == null) return;
    await db.rpc('decline_worker_bid', params: {'p_bid_id': bidId});
  }

  Stream<List<JobQuotation>> watchJobQuotations(String jobId) {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      final ctrl = _demoQuoteStreams[jobId] ??=
          StreamController<List<JobQuotation>>.broadcast();
      final existing = _demoQuotesByJob[jobId];
      if (existing != null && existing.isNotEmpty) {
        Future.microtask(() {
          if (!ctrl.isClosed) ctrl.add(List.unmodifiable(existing));
        });
      }
      return ctrl.stream;
    }
    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('quotations')
        .stream(primaryKey: ['id'])
        .eq('job_id', jobId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(JobQuotation.fromJson).toList());
  }

  Future<String?> acceptQuotation({
    required String jobId,
    required String quotationId,
    required String technicianId,
    required int totalPkr,
  }) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return '4829';
    }
    final db = _client;
    if (db == null) return null;

    // Prefer existing atomic accept_worker_bid RPC when a matching bid exists
    try {
      final bidRows = await db
          .from('job_bids')
          .select('id')
          .eq('job_id', jobId)
          .eq('worker_id', technicianId)
          .limit(1);
      if (bidRows.isNotEmpty) {
        final bidId = bidRows.first['id'].toString();
        final pin = await acceptBid(jobId: jobId, bidId: bidId);
        await db
            .from('quotations')
            .update({'status': 'accepted', 'updated_at': DateTime.now().toIso8601String()})
            .eq('id', quotationId);
        await db
            .from('quotations')
            .update({'status': 'rejected', 'updated_at': DateTime.now().toIso8601String()})
            .eq('job_id', jobId)
            .neq('id', quotationId);
        return pin;
      }
    } catch (_) {}

    // Fallback: directly confirm quotation and close competing ones
    await db
        .from('quotations')
        .update({'status': 'accepted', 'updated_at': DateTime.now().toIso8601String()})
        .eq('id', quotationId);
    await db
        .from('quotations')
        .update({'status': 'rejected', 'updated_at': DateTime.now().toIso8601String()})
        .eq('job_id', jobId)
        .neq('id', quotationId);
    await db.from('job_requests').update({
      'status': 'assigned',
      'assigned_worker_id': technicianId,
      'offer_price_pkr': totalPkr,
    }).eq('id', jobId);
    return null;
  }

  Stream<List<ChatThread>> watchJobChatThreads(String jobId) {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return Stream.value(
        List.unmodifiable(_demoThreadsByJob[jobId] ?? const []),
      );
    }
    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('chat_threads')
        .stream(primaryKey: ['id'])
        .eq('job_id', jobId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(ChatThread.fromJson).toList());
  }

  Future<ChatThread?> getOrCreateChatThread({
    required String jobId,
    required String technicianId,
    String? technicianName,
  }) async {
    final uid = currentUserId;
    if (uid == null) return null;
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      final list = _demoThreadsByJob[jobId] ??= [];
      final existing =
          list.where((t) => t.technicianId == technicianId).toList();
      if (existing.isNotEmpty) return existing.first;
      final created = ChatThread(
        id: 'demo-thread-$jobId-$technicianId',
        jobId: jobId,
        customerId: uid,
        technicianId: technicianId,
        technicianName: technicianName,
        createdAt: DateTime.now(),
      );
      list.add(created);
      return created;
    }
    final db = _client;
    if (db == null) return null;
    final existing = await db
        .from('chat_threads')
        .select('*')
        .eq('job_id', jobId)
        .eq('technician_id', technicianId)
        .limit(1);
    if (existing.isNotEmpty) {
      return ChatThread.fromJson(existing.first);
    }
    final inserted = await db
        .from('chat_threads')
        .insert({
          'job_id': jobId,
          'customer_id': uid,
          'technician_id': technicianId,
        })
        .select('*')
        .single();
    return ChatThread.fromJson(inserted);
  }

  Stream<List<ChatMessage>> watchChatMessages(String threadId) {
    if (threadId.startsWith('demo-thread-') || _isSandbox) {
      final ctrl = _demoMsgStreams[threadId] ??=
          StreamController<List<ChatMessage>>.broadcast();
      final existing = _demoMsgsByThread[threadId] ?? const [];
      Future.microtask(() {
        if (!ctrl.isClosed) ctrl.add(List.unmodifiable(existing));
      });
      return ctrl.stream;
    }
    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('thread_id', threadId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ChatMessage.fromJson).toList());
  }

  Future<CustomerAuthResult> sendChatMessage({
    required String threadId,
    required String messageType, // 'text' | 'voice'
    String? body,
    String? voiceNoteUrl,
    int? durationSec,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      return const CustomerAuthResult(ok: false, error: 'Sign in required.');
    }
    if (threadId.startsWith('demo-thread-') || _isSandbox) {
      final list = _demoMsgsByThread[threadId] ??= [];
      list.add(
        ChatMessage(
          id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
          threadId: threadId,
          senderId: uid,
          messageType: messageType,
          body: body,
          voiceNoteUrl: voiceNoteUrl,
          durationSec: durationSec,
          createdAt: DateTime.now(),
        ),
      );
      final ctrl = _demoMsgStreams[threadId];
      if (ctrl != null && !ctrl.isClosed) {
        ctrl.add(List.unmodifiable(list));
      }
      return const CustomerAuthResult(ok: true);
    }
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(ok: false, error: 'Offline.');
    }
    try {
      await db.from('chat_messages').insert({
        'thread_id': threadId,
        'sender_id': uid,
        'message_type': messageType,
        if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
        if (voiceNoteUrl != null && voiceNoteUrl.isNotEmpty)
          'voice_note_url': voiceNoteUrl,
        if (durationSec != null) 'duration_sec': durationSec,
      });
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: e.toString());
    }
  }

  Stream<List<ExtraWorkRequest>> watchExtraWorkRequests(String jobId) {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return const Stream.empty();
    }
    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('extra_work_requests')
        .stream(primaryKey: ['id'])
        .eq('job_id', jobId)
        .order('created_at', ascending: false)
        .map((rows) => rows.map(ExtraWorkRequest.fromJson).toList());
  }

  Future<CustomerAuthResult> respondExtraWorkRequest({
    required String requestId,
    required String status, // 'approved' | 'rejected'
  }) async {
    if (requestId.startsWith('demo-') || _isSandbox) {
      return const CustomerAuthResult(ok: true);
    }
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('extra_work_requests').update({
        'status': status,
        'responded_at': DateTime.now().toIso8601String(),
      }).eq('id', requestId);
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: e.toString());
    }
  }

  Future<CustomerAuthResult> updateCustomerPaymentStatus({
    required String jobId,
    required String paymentMethodExpected,
    required String paymentStatus, // 'paid' | 'partially_paid' | 'disputed'
  }) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return const CustomerAuthResult(ok: true);
    }
    final db = _client;
    if (db == null) {
      return const CustomerAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('job_requests').update({
        'payment_method_expected': paymentMethodExpected,
        'payment_status': paymentStatus,
      }).eq('id', jobId);
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: e.toString());
    }
  }

  Future<CustomerAuthResult> completeAndReview({
    required String jobId,
    required String workerId,
    required int rating,
    required String comment,
  }) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) {
      return const CustomerAuthResult(ok: true);
    }
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const CustomerAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      final profile = await fetchMyCustomerProfile();
      await db.from('job_requests').update({
        'status': 'completed',
        'worker_progress_pct': 100,
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', jobId);

      await db.from('reviews').insert({
        'job_id': jobId,
        'worker_id': workerId,
        'customer_id': uid,
        'customer_name': profile?.fullName ?? currentUserName,
        'rating': rating,
        'tags': ['On Time', 'Fair Price'],
        'comment': comment.trim(),
      });
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: e.toString());
    }
  }

  Future<CustomerAuthResult> submitSupportTicket({
    required String category,
    required String subject,
    required String description,
    String? jobId,
  }) async {
    if (_isSandbox) return const CustomerAuthResult(ok: true);
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const CustomerAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('support_tickets').insert({
        'reporter_id': uid,
        'reporter_role': 'customer',
        'category': category,
        'priority': category == 'sos' ? 'critical' : 'normal',
        'subject': subject.trim(),
        'description': description.trim(),
        if (jobId != null) 'job_id': jobId,
      });
      return const CustomerAuthResult(ok: true);
    } catch (e) {
      return CustomerAuthResult(ok: false, error: e.toString());
    }
  }
}
