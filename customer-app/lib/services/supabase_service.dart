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
        error: 'Supabase key missing in build — tap "Explore Preview Mode" below.',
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
      return CustomerAuthResult(ok: false, error: e.toString());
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
      return const CustomerAuthResult(ok: false, error: 'Supabase not configured.');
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
      return CustomerAuthResult(ok: false, error: e.toString());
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
        error: 'Supabase key missing — use Demo Preview mode below.',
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
      return CustomerAuthResult(ok: false, error: e.toString());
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
        error: 'Supabase key missing — use Demo Preview mode below.',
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
      return CustomerAuthResult(ok: false, error: e.toString());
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
    if ((existing as List).isEmpty) {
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
      final rows = await db
          .from('profiles')
          .select('id, full_name, phone, is_blocked, blocked_reason')
          .eq('id', uid)
          .limit(1);
      if ((rows as List).isEmpty) return null;
      final row = rows.first as Map<String, dynamic>;
      return CustomerProfileInfo(
        id: row['id'].toString(),
        fullName: (row['full_name'] ?? currentUserName).toString(),
        phone: (row['phone'] ?? '').toString(),
        isBlocked: row['is_blocked'] == true,
        blockedReason: row['blocked_reason']?.toString(),
      );
    } catch (_) {
      return null;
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
      final mapped = (rows as List)
          .map((e) => NeighborhoodZone.fromJson(e as Map<String, dynamic>))
          .toList();
      return mapped.isEmpty ? _fallbackZones : mapped;
    } catch (_) {
      return _fallbackZones;
    }
  }

  Future<List<WorkerProfile>> fetchVerifiedWorkers() async {
    if (_demoMode || _client == null) return _fallbackWorkers;
    try {
      final rows = await _client!
          .from('worker_profiles')
          .select('*, profile:profiles(full_name, phone)')
          .eq('kyc_status', 'verified')
          .eq('is_suspended', false);
      return (rows as List)
          .map((e) => WorkerProfile.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return _demoMode ? _fallbackWorkers : const [];
    }
  }

  Future<List<JobRequest>> fetchMyJobs() async {
    if (_isSandbox) {
      return List.unmodifiable(_demoJobs.reversed);
    }
    final db = _client!;
    final uid = currentUserId!;
    try {
      final rows = await db
          .from('job_requests')
          .select('*')
          .eq('customer_id', uid)
          .order('created_at', ascending: false)
          .limit(30);
      return (rows as List)
          .map((e) => JobRequest.fromJson(e as Map<String, dynamic>))
          .toList();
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
        createdAt: DateTime.now(),
      );
      _demoJobs.add(job);
      _demoBidsByJob[jobId] = [];
      final ctrl =
          _demoBidStreams[jobId] ??= StreamController<List<JobBid>>.broadcast();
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
          'status': 'open',
        })
        .select('*')
        .single();

    final job = JobRequest.fromJson(inserted);

    try {
      final token = _client?.auth.currentSession?.accessToken;
      await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/dispatch/trigger'),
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
      );
    } catch (_) {}

    return job;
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
