import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';

class ProAuthResult {
  final bool ok;
  final String? error;
  const ProAuthResult({required this.ok, this.error});
}

String _friendlyProAuthError(Object error, {bool isSignUp = false}) {
  debugPrint('ProAuth error: $error');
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

class ProSupabaseService extends ChangeNotifier {
  ProSupabaseService._();
  static final ProSupabaseService instance = ProSupabaseService._();

  bool _demoMode = false;
  bool get isDemoMode => _demoMode;
  bool get isSupabaseConfigured => ProConfig.supabaseAnonKey.isNotEmpty;

  SupabaseClient? get _client {
    if (!isSupabaseConfigured) return null;
    return Supabase.instance.client;
  }

  String? get currentUserId =>
      _demoMode ? _demoWorker.id : _client?.auth.currentUser?.id;

  bool get hasActiveSession =>
      _demoMode || (_client?.auth.currentUser != null);

  final StreamController<List<ProJobItem>> _demoJobsController =
      StreamController<List<ProJobItem>>.broadcast();
  final Map<String, List<ProChatThread>> _demoThreadsByJob = {};
  final Map<String, StreamController<List<ProChatMessage>>> _demoMsgStreams = {};
  final Map<String, List<ProChatMessage>> _demoMsgsByThread = {};

  ProWorkerProfile _demoWorker = ProWorkerProfile(
    id: 'demo-ustad-01',
    fullName: 'Ansar Ahmed',
    fullNameUr: 'انصار احمد',
    phone: '+92 336-2377416',
    trade: 'electrician',
    experienceYears: 6,
    cnicNumber: '42101-7482910-1',
    kycStatus: 'verified',
    isOnline: false,
    isBusy: false,
    isSuspended: false,
    rating: 4.94,
    reviewCount: 38,
    completedJobs: 42,
    startingRatePkr: 700,
    neighborhoodId: 'johar-7',
    lat: 24.9225,
    lng: 67.1294,
    passExpiresAt: DateTime.now().add(const Duration(days: 21)),
    bioEn: 'Master UPS, breaker panel, inverter AC wiring & fault specialist.',
  );

  List<ProJobItem> _demoJobs = [
    ProJobItem(
      id: 'demo-job-101',
      customerName: 'Bilal Raza',
      customerPhone: '+92 300-8219402',
      trade: 'electrician',
      titleEn: 'UPS Inverter Tripping Main Breaker',
      titleUr: 'یو پی ایس مین بریکر بار بار ٹرپ کر رہا ہے',
      description:
          'Main DB board trips every time UPS switches to battery backup in Block 7.',
      urgency: 'emergency',
      neighborhoodId: 'johar-7',
      addressNote: 'Street 4, near Rabia City Gate',
      lat: 24.9241,
      lng: 67.1312,
      offerPricePkr: 1500,
      estimatedMinPkr: 1200,
      estimatedMaxPkr: 1800,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(minutes: 4)),
    ),
    ProJobItem(
      id: 'demo-job-102',
      customerName: 'Ayesha Siddiqui',
      customerPhone: '+92 321-2948112',
      trade: 'electrician',
      titleEn: 'Bedroom Split AC Power Socket Burned',
      titleUr: 'اے سی پاور ساکٹ جل گیا ہے',
      description:
          'Need heavy-duty 32A breaker and socket replacement before evening.',
      urgency: 'same_day',
      neighborhoodId: 'johar-13',
      addressNote: 'Apartment 3B, Block 13 main road',
      lat: 24.9162,
      lng: 67.1258,
      offerPricePkr: 1200,
      estimatedMinPkr: 900,
      estimatedMaxPkr: 1500,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(minutes: 9)),
    ),
    ProJobItem(
      id: 'demo-job-103',
      customerName: 'Kamran Malik',
      customerPhone: '+92 333-4190221',
      trade: 'plumber',
      titleEn: 'Kitchen Sink Trap Pipe Leak',
      titleUr: 'کچن سنک پائپ لیکج',
      description: 'Water dripping underneath kitchen cabinet drain elbow.',
      urgency: 'same_day',
      neighborhoodId: 'johar-1',
      addressNote: 'House 18-B, Block 1',
      lat: 24.9288,
      lng: 67.1156,
      offerPricePkr: 900,
      status: 'open',
      createdAt: DateTime.now().subtract(const Duration(minutes: 12)),
    ),
  ];

  final List<ProJobItem> _demoCompletedJobs = [
    ProJobItem(
      id: 'demo-done-1',
      customerName: 'Faisal Qureshi',
      customerPhone: '+92 300-1112233',
      trade: 'electrician',
      titleEn: 'Ceiling Fan Capacitor & Dimmer Install',
      titleUr: 'پنکھے کا کپیسٹر اور ڈمر تبدیل',
      description: 'Replaced 2 ceiling fan capacitors and dimmer switch.',
      neighborhoodId: 'johar-7',
      addressNote: 'Block 7 House 42',
      lat: 24.9220,
      lng: 67.1288,
      offerPricePkr: 1100,
      status: 'completed',
      workerProgressPct: 100,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      completedAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
    ProJobItem(
      id: 'demo-done-2',
      customerName: 'Sana Tariq',
      customerPhone: '+92 345-8829100',
      trade: 'electrician',
      titleEn: 'Main Gate Video Bell & Relay Fix',
      titleUr: 'گیٹ بیل وائرنگ مرمت',
      description: 'Rewired transformer and push bell switch.',
      neighborhoodId: 'johar-13',
      addressNote: 'Block 13 Sector C',
      lat: 24.9150,
      lng: 67.1240,
      offerPricePkr: 1400,
      status: 'completed',
      workerProgressPct: 100,
      createdAt: DateTime.now().subtract(const Duration(days: 1)),
      completedAt: DateTime.now().subtract(const Duration(days: 1)),
    ),
  ];

  final List<ProPassTransaction> _demoTransactions = [
    ProPassTransaction(
      id: 'tx-demo-1',
      planDays: 30,
      amountPkr: 1499,
      provider: 'NayaPay',
      walletPhone: '03362377416',
      referenceCode: 'NP-8824109',
      status: 'verified',
      createdAt: DateTime.now().subtract(const Duration(days: 9)),
    ),
  ];

  Future<void> initialize() async {
    if (!isSupabaseConfigured) return;
    await Supabase.initialize(
      url: ProConfig.supabaseUrl,
      anonKey: ProConfig.supabaseAnonKey,
    );
  }

  static String? toE164Pakistan(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('92') && digits.length == 12) return '+$digits';
    if (digits.startsWith('03') && digits.length == 11) {
      return '+92${digits.substring(1)}';
    }
    if (digits.startsWith('3') && digits.length == 10) return '+92$digits';
    return null;
  }

  void enterDemoMode({String? name, String? phone, String? trade}) {
    _demoMode = true;
    _demoWorker = _demoWorker.copyWith(
      fullName: (name != null && name.trim().isNotEmpty) ? name.trim() : null,
      phone: (phone != null && phone.trim().isNotEmpty) ? phone.trim() : null,
      trade: (trade != null && trade.isNotEmpty) ? trade : null,
    );
    notifyListeners();
    _emitDemoJobs();
  }

  void _emitDemoJobs() {
    if (!_demoJobsController.isClosed) {
      _demoJobsController.add(List.unmodifiable(_demoJobs));
    }
  }

  static const String pendingKycNotice =
      'New accounts require quick CNIC verification by UstadPlace before going online.';

  Future<ProAuthResult> sendPhoneOtp(
    String rawPhone, {
    String? name,
    String? trade,
  }) async {
    final e164 = toE164Pakistan(rawPhone);
    if (e164 == null) {
      return const ProAuthResult(
        ok: false,
        error: 'Enter a valid Pakistani number (+92 3XX-XXXXXXX or 03XX-XXXXXXX).',
      );
    }
    final db = _client;
    if (db == null) {
      return const ProAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      await db.auth.signInWithOtp(
        phone: e164,
        shouldCreateUser: true,
        data: {
          if (name != null && name.trim().isNotEmpty) 'full_name': name.trim(),
          if (trade != null && trade.trim().isNotEmpty) 'trade': trade.trim(),
          'requested_role': 'worker',
        },
      );
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: _friendlyProAuthError(e));
    }
  }

  Future<ProAuthResult> verifyPhoneOtp({
    required String rawPhone,
    required String token,
    String? name,
    String? trade,
  }) async {
    final e164 = toE164Pakistan(rawPhone);
    if (e164 == null) {
      return const ProAuthResult(ok: false, error: 'Invalid phone number.');
    }
    final db = _client;
    if (db == null) {
      return const ProAuthResult(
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
        return const ProAuthResult(
          ok: false,
          error: 'OTP verification failed. Please try again.',
        );
      }
      _demoMode = false;
      await _ensureWorkerBaseProfile(
        uid: user.id,
        name: name,
        phone: e164,
      );
      final existingWorker = await db
          .from('worker_profiles')
          .select('id')
          .eq('id', user.id)
          .limit(1);
      if (existingWorker.isEmpty) {
        await _ensureStarterWorkerRow(
          uid: user.id,
          isOnline: false,
          trade: (trade != null && trade.trim().isNotEmpty)
              ? trade.trim()
              : 'electrician',
        );
      }
      notifyListeners();
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: _friendlyProAuthError(e));
    }
  }

  Future<ProAuthResult> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final db = _client;
    if (db == null) {
      return const ProAuthResult(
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
        return const ProAuthResult(ok: false, error: 'Invalid credentials.');
      }
      _demoMode = false;
      notifyListeners();
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: _friendlyProAuthError(e));
    }
  }

  Future<ProAuthResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    String trade = 'electrician',
  }) async {
    final db = _client;
    if (db == null) {
      return const ProAuthResult(
        ok: false,
        error: 'Service is temporarily unavailable. Please try again later.',
      );
    }
    try {
      final normalizedPhone = toE164Pakistan(phone) ?? phone.trim();
      final cleanName = fullName.trim().isNotEmpty
          ? fullName.trim()
          : 'UstadPlace Technician';
      final cleanTrade = trade.trim().isNotEmpty ? trade.trim() : 'electrician';
      final res = await db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': cleanName,
          'phone': normalizedPhone,
          'trade': cleanTrade,
          'requested_role': 'worker',
        },
      );
      if (res.user == null) {
        return const ProAuthResult(ok: false, error: 'Sign up failed.');
      }
      if (res.session != null) {
        await _ensureWorkerBaseProfile(
          uid: res.user!.id,
          name: cleanName,
          phone: normalizedPhone,
        );
        final existingWorker = await db
            .from('worker_profiles')
            .select('id')
            .eq('id', res.user!.id)
            .limit(1);
        if (existingWorker.isEmpty) {
          await _ensureStarterWorkerRow(
            uid: res.user!.id,
            isOnline: false,
            trade: cleanTrade,
          );
        }
      }
      _demoMode = false;
      notifyListeners();
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: _friendlyProAuthError(e, isSignUp: true));
    }
  }

  Future<void> _ensureWorkerBaseProfile({
    required String uid,
    String? name,
    String? phone,
  }) async {
    final db = _client;
    if (db == null) return null;
    final existing =
        await db.from('profiles').select('id').eq('id', uid).limit(1);
    if ((existing as List).isEmpty) {
      final metaName =
          db.auth.currentUser?.userMetadata?['full_name']?.toString().trim();
      final resolvedName = (name != null && name.trim().isNotEmpty)
          ? name.trim()
          : (metaName != null && metaName.isNotEmpty
              ? metaName
              : 'Karachi Technician');
      final authPhone = db.auth.currentUser?.phone?.trim();
      final resolvedPhone = (phone != null && phone.trim().isNotEmpty)
          ? phone.trim()
          : (authPhone != null && authPhone.isNotEmpty
              ? authPhone
              : 'user-${uid.substring(0, 8)}');
      try {
        await db.from('profiles').insert({
          'id': uid,
          'full_name': resolvedName,
          'phone': resolvedPhone,
          'role': 'worker',
        });
      } catch (_) {
        // Fallback if phone already exists on another profile row.
        await db.from('profiles').insert({
          'id': uid,
          'full_name': resolvedName,
          'phone': 'user-${uid.substring(0, 8)}',
          'role': 'worker',
        });
      }
    }
  }

  Future<ProWorkerProfile?> fetchMyWorkerProfile() async {
    if (_demoMode) return _demoWorker;
    final db = _client;
    final uid = _client?.auth.currentUser?.id;
    if (db == null || uid == null) return null;

    final data = await db
        .from('worker_profiles')
        .select('*, profile:profiles!worker_profiles_id_fkey(full_name, phone)')
        .eq('id', uid)
        .maybeSingle();

    if (data != null) {
      return ProWorkerProfile.fromJson(data);
    }

    // User exists in profiles but hasn't completed KYC onboarding yet
    final baseProfile =
        await db.from('profiles').select('full_name, phone').eq('id', uid).maybeSingle();
    return ProWorkerProfile(
      id: uid,
      fullName: (baseProfile?['full_name'] ?? 'New Technician').toString(),
      fullNameUr: (baseProfile?['full_name'] ?? 'نیا استاد').toString(),
      phone: (baseProfile?['phone'] ?? '').toString(),
      trade: 'electrician',
      experienceYears: 1,
      kycStatus: 'pending',
      isOnline: false,
      isBusy: false,
      isSuspended: false,
      rating: 5.0,
      reviewCount: 0,
      completedJobs: 0,
      startingRatePkr: 700,
      neighborhoodId: ProConfig.pilotZones.first.id,
      lat: ProConfig.pilotZones.first.lat,
      lng: ProConfig.pilotZones.first.lng,
      passExpiresAt: DateTime.now(),
      bioEn: 'Complete CNIC Photo Check to go online and accept repair jobs.',
    );
  }

  Stream<List<ProJobItem>> watchOpenJobs({String? tradeFilter}) {
    if (_demoMode) {
      Future.microtask(_emitDemoJobs);
      return _demoJobsController.stream.map((items) {
        return items
            .where((j) =>
                j.status == 'open' &&
                (tradeFilter == null || j.trade == tradeFilter))
            .toList();
      });
    }
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return Stream<List<ProJobItem>>.empty();

    late StreamController<List<ProJobItem>> controller;
    RealtimeChannel? channel;
    Timer? pollTimer;

    Future<void> refresh() async {
      if (controller.isClosed) return null;
      try {
        final raw = await db.rpc(
          'get_open_jobs_summary',
          params: {'p_trade': tradeFilter},
        );
        if (controller.isClosed) return null;
        if (raw is List) {
          final items = raw
              .whereType()
              .map((row) => ProJobItem.fromJson(Map<String, dynamic>.from(row)))
              .toList();
          controller.add(items);
        }
      } catch (_) {}
    }

    controller = StreamController<List<ProJobItem>>(
      onListen: () {
        refresh();
        channel = db
            .channel('pro-open-jobs-$uid-${DateTime.now().millisecondsSinceEpoch}')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'notifications',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'technician_id',
                value: uid,
              ),
              callback: (_) => refresh(),
            )
            .subscribe();
        pollTimer = Timer.periodic(const Duration(seconds: 6), (_) => refresh());
      },
      onCancel: () async {
        pollTimer?.cancel();
        if (channel != null) {
          await db.removeChannel(channel!);
        }
        await controller.close();
      },
    );
    return controller.stream;
  }

  Stream<Map<String, dynamic>> watchIncomingNotifications() {
    if (_demoMode) return Stream<Map<String, dynamic>>.empty();
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return Stream<Map<String, dynamic>>.empty();

    late StreamController<Map<String, dynamic>> controller;
    RealtimeChannel? channel;
    Timer? pollTimer;
    final seenIds = <String>{};
    final startedAt = DateTime.now().toUtc().subtract(const Duration(seconds: 15));

    void emitRow(Map<String, dynamic> row) {
      if (controller.isClosed) return;
      final id = (row['id'] ?? '').toString();
      if (id.isEmpty || seenIds.contains(id)) return;
      final createdAt = DateTime.tryParse((row['created_at'] ?? '').toString())?.toUtc();
      if (createdAt != null && createdAt.isBefore(startedAt)) {
        seenIds.add(id);
        return;
      }
      seenIds.add(id);
      controller.add(row);
    }

    Future<void> pollLatest() async {
      if (controller.isClosed) return null;
      try {
        final rows = await db
            .from('notifications')
            .select('*')
            .eq('technician_id', uid)
            .gte('created_at', startedAt.toIso8601String())
            .order('created_at', ascending: false)
            .limit(10);
        for (final row in rows) {
          emitRow(Map<String, dynamic>.from(row));
        }
      } catch (_) {}
    }

    controller = StreamController<Map<String, dynamic>>(
      onListen: () {
        channel = db
            .channel('pro-notifs-$uid-${DateTime.now().millisecondsSinceEpoch}')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'notifications',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'technician_id',
                value: uid,
              ),
              callback: (payload) {
                emitRow(Map<String, dynamic>.from(payload.newRecord));
              },
            )
            .subscribe();
        pollTimer = Timer.periodic(const Duration(seconds: 5), (_) => pollLatest());
      },
      onCancel: () async {
        pollTimer?.cancel();
        if (channel != null) {
          await db.removeChannel(channel!);
        }
        await controller.close();
      },
    );
    return controller.stream;
  }

  Future<Map<String, dynamic>?> fetchCustomerProfileForWorker({
    required String customerId,
    String? jobId,
  }) async {
    if (_demoMode) {
      return {
        'id': customerId,
        'full_name': 'Demo Homeowner',
        'home_address': 'Flat A-311, Shumail Complex',
        'neighborhood_id': 'johar-7',
        'phone_display': 'Hidden until quote accepted',
        'phone_unlocked': false,
        'total_jobs': 3,
        'completed_jobs': 2,
      };
    }
    final db = _client;
    if (db == null) return null;
    try {
      final raw = await db.rpc(
        'get_customer_profile_for_worker',
        params: {
          'p_customer_id': customerId,
          'p_job_id': jobId,
        },
      );
      if (raw is List && raw.isNotEmpty && raw.first is Map) {
        return Map<String, dynamic>.from(raw.first as Map);
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<ProJobItem?> fetchActiveJob() async {
    if (_demoMode) {
      final active = _demoJobs
          .where((j) =>
              j.assignedWorkerId == _demoWorker.id &&
              (j.status == 'assigned' || j.status == 'arriving'))
          .toList();
      return active.isEmpty ? null : active.first;
    }
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return null;
    final row = await db
        .from('job_requests')
        .select('*')
        .eq('assigned_worker_id', uid)
        .inFilter('status', ['assigned', 'arriving'])
        .order('created_at', ascending: false)
        .limit(1)
        .maybeSingle();
    if (row == null) return null;
    return ProJobItem.fromJson(row);
  }

  Future<List<ProJobItem>> fetchCompletedJobs() async {
    if (_demoMode) return List.unmodifiable(_demoCompletedJobs);
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return const [];
    final rows = await db
        .from('job_requests')
        .select('*')
        .eq('assigned_worker_id', uid)
        .eq('status', 'completed')
        .order('completed_at', ascending: false)
        .limit(40);
    return rows.map(ProJobItem.fromJson).toList();
  }

  Future<List<ProPassTransaction>> fetchPassTransactions() async {
    if (_demoMode) return List.unmodifiable(_demoTransactions);
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return const [];
    final rows = await db
        .from('pass_transactions')
        .select('*')
        .eq('worker_id', uid)
        .order('created_at', ascending: false)
        .limit(20);
    return rows.map(ProPassTransaction.fromJson).toList();
  }

  Future<void> _ensureStarterWorkerRow({
    required String uid,
    required bool isOnline,
    String trade = 'electrician',
    String? neighborhoodId,
    int startingRatePkr = 700,
    int experienceYears = 1,
    String? bioEn,
    double? lat,
    double? lng,
  }) async {
    final db = _client;
    if (db == null) return null;
    await _ensureWorkerBaseProfile(uid: uid);
    final zone = ProConfig.pilotZones.firstWhere(
      (z) => z.id == neighborhoodId,
      orElse: () => ProConfig.pilotZones.first,
    );
    final safeLat = lat ?? zone.lat;
    final safeLng = lng ?? zone.lng;
    await db.from('worker_profiles').insert({
      'id': uid,
      'trade': trade,
      'cnic_number': 'PENDING-${uid.substring(0, 8)}',
      'kyc_status': 'pending',
      'is_online': isOnline,
      'neighborhood_id': zone.id,
      'starting_rate_pkr': startingRatePkr.clamp(300, 50000),
      'experience_years': experienceYears.clamp(0, 60),
      'bio_en': (bioEn != null && bioEn.trim().isNotEmpty)
          ? bioEn.trim()
          : 'Complete CNIC Photo Check to go verified.',
      'lat': safeLat,
      'lng': safeLng,
      'location': 'SRID=4326;POINT($safeLng $safeLat)',
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<ProAuthResult> toggleDuty({
    required bool isOnline,
    double? lat,
    double? lng,
  }) async {
    if (_demoMode) {
      _demoWorker = _demoWorker.copyWith(
        isOnline: isOnline,
        lat: lat ?? _demoWorker.lat,
        lng: lng ?? _demoWorker.lng,
      );
      notifyListeners();
      return const ProAuthResult(ok: true);
    }
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      final patch = <String, dynamic>{
        'is_online': isOnline,
        if (isOnline) 'last_heartbeat_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };
      if (lat != null && lng != null) {
        patch['lat'] = lat;
        patch['lng'] = lng;
        patch['location'] = 'SRID=4326;POINT($lng $lat)';
      }
      final updated = await db
          .from('worker_profiles')
          .update(patch)
          .eq('id', uid)
          .select('id, is_online');

      if ((updated as List).isEmpty) {
        await _ensureStarterWorkerRow(
          uid: uid,
          isOnline: isOnline,
          lat: lat,
          lng: lng,
        );
        // protect_worker_insert_defaults forces is_online=false on INSERT;
        // apply desired duty state immediately after starter row creation.
        if (isOnline) {
          await db.from('worker_profiles').update(patch).eq('id', uid);
        }
      }
      return const ProAuthResult(ok: true);
    } catch (e) {
      final msg = e.toString();
      if (msg.contains('suspended technicians cannot go online')) {
        return const ProAuthResult(
          ok: false,
          error:
              'Account suspended — contact UstadPlace support to reactivate duty access.',
        );
      }
      return ProAuthResult(ok: false, error: msg);
    }
  }

  Future<ProAuthResult> updateAccountSettings({
    required String fullName,
    required String trade,
    required String neighborhoodId,
    required int startingRatePkr,
    required int experienceYears,
    required String bioEn,
  }) async {
    final zone = ProConfig.pilotZones.firstWhere(
      (z) => z.id == neighborhoodId,
      orElse: () => ProConfig.pilotZones.first,
    );

    if (_demoMode) {
      _demoWorker = _demoWorker.copyWith(
        fullName: fullName.trim(),
        fullNameUr: fullName.trim(),
        trade: trade,
        neighborhoodId: zone.id,
        lat: zone.lat,
        lng: zone.lng,
        startingRatePkr: startingRatePkr,
        experienceYears: experienceYears,
        bioEn: bioEn.trim(),
      );
      notifyListeners();
      return const ProAuthResult(ok: true);
    }

    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }

    try {
      await db.from('profiles').update({
        'full_name': fullName.trim(),
      }).eq('id', uid);

      final updated = await db
          .from('worker_profiles')
          .update({
            'full_name_ur': fullName.trim(),
            'trade': trade,
            'neighborhood_id': zone.id,
            'lat': zone.lat,
            'lng': zone.lng,
            'location': 'SRID=4326;POINT(${zone.lng} ${zone.lat})',
            'starting_rate_pkr': startingRatePkr.clamp(300, 50000),
            'experience_years': experienceYears.clamp(0, 60),
            'bio_en': bioEn.trim(),
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', uid)
          .select('id');

      if ((updated as List).isEmpty) {
        await _ensureStarterWorkerRow(
          uid: uid,
          isOnline: false,
          trade: trade,
          neighborhoodId: zone.id,
          startingRatePkr: startingRatePkr,
          experienceYears: experienceYears,
          bioEn: bioEn,
        );
      }
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<String?> uploadKycImage({
    required String kind,
    required Uint8List bytes,
  }) async {
    if (_demoMode) return 'demo://$kind.jpg';
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return null;
    final objectPath = '$uid/${kind}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await db.storage.from('kyc-documents').uploadBinary(
          objectPath,
          bytes,
          fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
        );
    return 'storage://kyc-documents/$objectPath';
  }

  Future<ProAuthResult> submitKycOnboarding({
    required String fullName,
    required String phone,
    required String trade,
    required String cnicNumber,
    required String neighborhoodId,
    required int experienceYears,
    required int startingRatePkr,
    required String bioEn,
    required String cnicFrontUrl,
    required String cnicBackUrl,
    required String selfieUrl,
  }) async {
    final zone = ProConfig.pilotZones.firstWhere(
      (z) => z.id == neighborhoodId,
      orElse: () => ProConfig.pilotZones.first,
    );

    if (_demoMode) {
      _demoWorker = _demoWorker.copyWith(
        fullName: fullName.trim(),
        phone: phone.trim(),
        trade: trade,
        cnicNumber: cnicNumber.trim(),
        neighborhoodId: zone.id,
        experienceYears: experienceYears,
        startingRatePkr: startingRatePkr,
        bioEn: bioEn.trim(),
        cnicFrontUrl: cnicFrontUrl,
        cnicBackUrl: cnicBackUrl,
        selfieUrl: selfieUrl,
        kycStatus: 'verified',
      );
      notifyListeners();
      return const ProAuthResult(ok: true);
    }

    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }

    try {
      final existingProfile = await db
          .from('profiles')
          .select('id, phone')
          .eq('id', uid)
          .maybeSingle();

      if (existingProfile == null) {
        await db.from('profiles').insert({
          'id': uid,
          'full_name': fullName.trim().isNotEmpty
              ? fullName.trim()
              : 'Karachi Technician',
          'phone': phone.trim().isNotEmpty
              ? (toE164Pakistan(phone) ?? phone.trim())
              : 'user-${uid.substring(0, 8)}',
          'role': 'worker',
        });
      } else {
        final profilePatch = <String, dynamic>{
          if (fullName.trim().isNotEmpty) 'full_name': fullName.trim(),
        };
        if (phone.trim().isNotEmpty) {
          profilePatch['phone'] = toE164Pakistan(phone) ?? phone.trim();
        }
        if (profilePatch.isNotEmpty) {
          await db.from('profiles').update(profilePatch).eq('id', uid);
        }
      }

      final existingWorker = await db
          .from('worker_profiles')
          .select('id')
          .eq('id', uid)
          .maybeSingle();

      final workerFields = <String, dynamic>{
        'full_name_ur': fullName.trim(),
        'trade': trade,
        'experience_years': experienceYears,
        'cnic_number': cnicNumber.trim(),
        'cnic_front_url': cnicFrontUrl,
        'cnic_back_url': cnicBackUrl,
        'selfie_url': selfieUrl,
        'avatar_url': selfieUrl,
        'neighborhood_id': zone.id,
        'starting_rate_pkr': startingRatePkr.clamp(300, 50000),
        'bio_en': bioEn.trim(),
        'lat': zone.lat,
        'lng': zone.lng,
        'location': 'SRID=4326;POINT(${zone.lng} ${zone.lat})',
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (existingWorker == null) {
        await db.from('worker_profiles').insert({
          'id': uid,
          'kyc_status': 'pending',
          ...workerFields,
        });
      } else {
        await db.from('worker_profiles').update(workerFields).eq('id', uid);
      }

      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> submitBid({
    required String jobId,
    required int amountPkr,
    required int etaMinutes,
    String? note,
  }) async {
    if (_demoMode) {
      // Simulate customer accepting the technician bid cleanly in Sandbox mode
      _demoJobs = _demoJobs.map((j) {
        if (j.id != jobId) return j;
        return j.copyWith(
          status: 'assigned',
          assignedWorkerId: _demoWorker.id,
          offerPricePkr: amountPkr,
          workerProgressPct: 25,
        );
      }).toList();
      _demoWorker = _demoWorker.copyWith(isBusy: true);
      _emitDemoJobs();
      notifyListeners();
      return const ProAuthResult(ok: true);
    }

    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('job_bids').upsert(
        {
          'job_id': jobId,
          'worker_id': uid,
          'amount_pkr': amountPkr,
          'eta_minutes': etaMinutes,
          'note': note?.trim(),
          'status': 'pending',
        },
        onConflict: 'job_id,worker_id',
      );
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<String?> uploadJobMediaBytes({
    required String folder,
    required String filename,
    required Uint8List bytes,
    required String contentType,
  }) async {
    if (_demoMode) return 'demo://job-media/$folder/$filename';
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
    if (clean.startsWith('demo://') || _demoMode) return null;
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

  Future<ProChatThread?> getOrCreateChatThread({
    required String jobId,
    required String customerId,
  }) async {
    final uid = currentUserId;
    if (uid == null) return null;
    if (_demoMode) {
      final list = _demoThreadsByJob[jobId] ??= [];
      final existing = list.where((t) => t.technicianId == uid).toList();
      if (existing.isNotEmpty) return existing.first;
      final created = ProChatThread(
        id: 'demo-thread-$jobId-$uid',
        jobId: jobId,
        customerId: customerId,
        technicianId: uid,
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
        .eq('technician_id', uid)
        .limit(1);
    if (existing.isNotEmpty) {
      return ProChatThread.fromJson(existing.first);
    }
    final inserted = await db
        .from('chat_threads')
        .insert({
          'job_id': jobId,
          'customer_id': customerId,
          'technician_id': uid,
        })
        .select('*')
        .single();
    return ProChatThread.fromJson(inserted);
  }

  Stream<List<ProChatMessage>> watchChatMessages(String threadId) {
    if (_demoMode || threadId.startsWith('demo-thread-')) {
      final ctrl = _demoMsgStreams[threadId] ??=
          StreamController<List<ProChatMessage>>.broadcast();
      final existing = _demoMsgsByThread[threadId] ?? const [];
      Future.microtask(() {
        if (!ctrl.isClosed) ctrl.add(List.unmodifiable(existing));
      });
      return ctrl.stream;
    }
    final db = _client;
    if (db == null) return Stream<List<ProChatMessage>>.empty();
    return db
        .from('chat_messages')
        .stream(primaryKey: ['id'])
        .eq('thread_id', threadId)
        .order('created_at', ascending: true)
        .map((rows) => rows.map(ProChatMessage.fromJson).toList());
  }

  Future<ProAuthResult> sendChatMessage({
    required String threadId,
    required String messageType, // 'text' | 'voice'
    String? body,
    String? voiceNoteUrl,
    int? durationSec,
  }) async {
    final uid = currentUserId;
    if (uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }
    if (_demoMode || threadId.startsWith('demo-thread-')) {
      final list = _demoMsgsByThread[threadId] ??= [];
      list.add(
        ProChatMessage(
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
      return const ProAuthResult(ok: true);
    }
    final db = _client;
    if (db == null) return const ProAuthResult(ok: false, error: 'Offline.');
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
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> submitStructuredQuotation({
    required String jobId,
    required int laborPkr,
    required int partsPkr,
    required int additionalPkr,
    required String workScope,
    String? warrantyTerms,
    int etaMinutes = 20,
  }) async {
    final total = laborPkr + partsPkr + additionalPkr;
    if (workScope.trim().isEmpty) {
      return const ProAuthResult(
        ok: false,
        error: 'Work scope description is required.',
      );
    }
    if (_demoMode) {
      return submitBid(
        jobId: jobId,
        amountPkr: total,
        etaMinutes: etaMinutes,
        note: workScope,
      );
    }

    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }

    try {
      final existing = await db
          .from('quotations')
          .select('id, status')
          .eq('job_id', jobId)
          .eq('technician_id', uid)
          .maybeSingle();
      if (existing != null) {
        final existingStatus = (existing['status'] ?? '').toString();
        if (existingStatus == 'cancelled' ||
            existingStatus == 'withdrawn' ||
            existingStatus == 'deleted') {
          return const ProAuthResult(
            ok: false,
            error:
                'This quote was cancelled or deleted and cannot be resubmitted.',
          );
        }
        if (existingStatus == 'accepted') {
          return const ProAuthResult(
            ok: false,
            error: 'This quote has already been accepted.',
          );
        }
      }

      await db.from('quotations').upsert(
        {
          'job_id': jobId,
          'technician_id': uid,
          'labor_pkr': laborPkr,
          'parts_pkr': partsPkr,
          'additional_pkr': additionalPkr,
          'work_scope': workScope.trim(),
          if (warrantyTerms != null && warrantyTerms.trim().isNotEmpty)
            'warranty_terms': warrantyTerms.trim(),
          'status': 'pending',
          'updated_at': DateTime.now().toIso8601String(),
        },
        onConflict: 'job_id,technician_id',
      );

      // Keep job_bids synced for compatibility with existing accept_worker_bid RPC
      await db.from('job_bids').upsert(
        {
          'job_id': jobId,
          'worker_id': uid,
          'amount_pkr': total,
          'eta_minutes': etaMinutes,
          'note': workScope.trim(),
          'status': 'pending',
        },
        onConflict: 'job_id,worker_id',
      );

      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: _friendlyProAuthError(e));
    }
  }

  Future<ProAuthResult> cancelOrDeleteQuotation({
    required String quotationId,
    required String action, // 'withdraw' | 'cancel' | 'delete'
    String? reason,
  }) async {
    final db = _client;
    if (db == null) {
      return const ProAuthResult(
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
      return const ProAuthResult(ok: true);
    } catch (e) {
      debugPrint('cancelOrDeleteQuotation error: $e');
      return const ProAuthResult(
        ok: false,
        error: 'Could not update this quote. Please try again.',
      );
    }
  }

  Future<Map<String, Map<String, dynamic>>> fetchMyQuotesByJob() async {
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return const {};
    try {
      final rows = await db
          .from('quotations')
          .select('id, job_id, status, total_pkr, labor_pkr, parts_pkr, additional_pkr, cancelled_by_role, deleted_at')
          .eq('technician_id', uid);
      final map = <String, Map<String, dynamic>>{};
      for (final raw in rows as List) {
        final r = Map<String, dynamic>.from(raw as Map);
        final jid = (r['job_id'] ?? '').toString();
        if (jid.isNotEmpty) map[jid] = r;
      }
      return map;
    } catch (e) {
      debugPrint('fetchMyQuotesByJob error: $e');
      return const {};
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

  Future<ProAuthResult> verifyStartPin({
    required String jobId,
    required String pin,
  }) async {
    if (_demoMode) {
      if (pin.trim() != '4829') {
        return const ProAuthResult(
          ok: false,
          error: 'Demo Start PIN is 4829 — ask homeowner for their 4-digit code.',
        );
      }
      _demoJobs = _demoJobs.map((j) {
        if (j.id != jobId) return j;
        return j.copyWith(
          status: 'arriving',
          workerProgressPct: 75,
          pinVerifiedAt: DateTime.now(),
        );
      }).toList();
      notifyListeners();
      return const ProAuthResult(ok: true);
    }

    final db = _client;
    if (db == null) return const ProAuthResult(ok: false, error: 'Offline.');
    try {
      await db.rpc('verify_job_start_pin', params: {
        'p_job_id': jobId,
        'p_pin': pin.trim(),
      });
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<void> updateJobProgress(String jobId, int pct) async {
    if (_demoMode) {
      _demoJobs = _demoJobs
          .map((j) => j.id == jobId ? j.copyWith(workerProgressPct: pct) : j)
          .toList();
      notifyListeners();
      return null;
    }
    final db = _client;
    if (db == null) return null;
    await db
        .from('job_requests')
        .update({'worker_progress_pct': pct.clamp(0, 100)}).eq('id', jobId);
  }

  Future<void> sendHeartbeat() async {
    if (_demoMode) return null;
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return null;
    try {
      await db
          .from('worker_profiles')
          .update({'last_heartbeat_at': DateTime.now().toIso8601String()})
          .eq('id', uid)
          .eq('is_online', true);
    } catch (_) {}
  }

  Future<ProAuthResult> submitExtraWorkRequest({
    required String jobId,
    required String description,
    required int additionalPkr,
  }) async {
    if (description.trim().isEmpty || additionalPkr <= 0) {
      return const ProAuthResult(
        ok: false,
        error: 'Enter a description and positive PKR amount.',
      );
    }
    if (_demoMode) {
      return const ProAuthResult(ok: true);
    }
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('extra_work_requests').insert({
        'job_id': jobId,
        'technician_id': uid,
        'description': description.trim(),
        'additional_pkr': additionalPkr,
        'status': 'pending',
      });
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> completeJob(
    String jobId, {
    String paymentStatus = 'paid',
  }) async {
    if (_demoMode) {
      final jobIdx = _demoJobs.indexWhere((j) => j.id == jobId);
      if (jobIdx >= 0) {
        final done = _demoJobs[jobIdx].copyWith(
          status: 'completed',
          workerProgressPct: 100,
          completedAt: DateTime.now(),
        );
        _demoCompletedJobs.insert(0, done);
        _demoJobs.removeAt(jobIdx);
      }
      _demoWorker = _demoWorker.copyWith(
        isBusy: false,
        completedJobs: _demoWorker.completedJobs + 1,
      );
      _emitDemoJobs();
      notifyListeners();
      return const ProAuthResult(ok: true);
    }

    final db = _client;
    if (db == null) return const ProAuthResult(ok: false, error: 'Offline.');
    try {
      // Preserve customer 'disputed' status — technician claim cannot override it.
      final existing = await db
          .from('job_requests')
          .select('payment_status')
          .eq('id', jobId)
          .limit(1);
      final currentPaymentStatus = existing.isNotEmpty
          ? (existing.first['payment_status']?.toString() ?? 'unpaid')
          : 'unpaid';
      final nextPaymentStatus =
          currentPaymentStatus == 'disputed' ? 'disputed' : paymentStatus;

      await db.from('job_requests').update({
        'status': 'completed',
        'worker_progress_pct': 100,
        'payment_status': nextPaymentStatus,
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', jobId);
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> submitPassPayment({
    required int planDays,
    required int amountPkr,
    required String provider,
    required String walletPhone,
    required String referenceCode,
  }) async {
    if (_demoMode) {
      _demoTransactions.insert(
        0,
        ProPassTransaction(
          id: 'tx-${DateTime.now().millisecondsSinceEpoch}',
          planDays: planDays,
          amountPkr: amountPkr,
          provider: provider,
          walletPhone: walletPhone,
          referenceCode: referenceCode,
          status: 'verified',
          createdAt: DateTime.now(),
        ),
      );
      final currentEnd = _demoWorker.passExpiresAt.isAfter(DateTime.now())
          ? _demoWorker.passExpiresAt
          : DateTime.now();
      _demoWorker = _demoWorker.copyWith(
        passExpiresAt: currentEnd.add(Duration(days: planDays)),
      );
      notifyListeners();
      return const ProAuthResult(ok: true);
    }

    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('pass_transactions').insert({
        'worker_id': uid,
        'plan_days': planDays,
        'amount_pkr': amountPkr,
        'provider': provider,
        'wallet_phone': walletPhone,
        'reference_code': referenceCode,
        'status': 'pending',
      });
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> submitSupportTicket({
    required String category,
    required String subject,
    required String description,
    String? jobId,
  }) async {
    if (_demoMode) return const ProAuthResult(ok: true);
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) {
      return const ProAuthResult(ok: false, error: 'Sign in required.');
    }
    try {
      await db.from('support_tickets').insert({
        if (jobId != null) 'job_id': jobId,
        'reporter_id': uid,
        'reporter_role': 'worker',
        'category': category,
        'priority': 'high',
        'subject': subject.trim(),
        'description': description.trim(),
        'status': 'open',
      });
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<void> registerPushToken({
    required String token,
    required String platform,
  }) async {
    if (_demoMode) return null;
    final db = _client;
    final uid = _client?.auth.currentUser?.id;
    if (db == null || uid == null) return null;
    await db.from('device_push_tokens').upsert(
      {
        'user_id': uid,
        'app_flavor': ProConfig.appFlavor,
        'platform': platform,
        'fcm_token': token,
        'is_active': true,
        'updated_at': DateTime.now().toIso8601String(),
      },
      onConflict: 'user_id,fcm_token',
    );
  }

  Future<void> signOut() async {
    _demoMode = false;
    await _client?.auth.signOut();
    notifyListeners();
  }
}
