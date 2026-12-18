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

  Future<ProAuthResult> sendPhoneOtp(String rawPhone, {String? name}) async {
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
        error: 'Supabase key missing in build — use Demo Mode or configure SUPABASE_ANON_KEY.',
      );
    }
    try {
      await db.auth.signInWithOtp(
        phone: e164,
        shouldCreateUser: true,
        data: {
          if (name != null && name.trim().isNotEmpty) 'full_name': name.trim(),
          'requested_role': 'worker',
        },
      );
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> verifyPhoneOtp({
    required String rawPhone,
    required String token,
    String? name,
  }) async {
    final e164 = toE164Pakistan(rawPhone);
    if (e164 == null) {
      return const ProAuthResult(ok: false, error: 'Invalid phone number.');
    }
    final db = _client;
    if (db == null) {
      return const ProAuthResult(ok: false, error: 'Supabase not configured.');
    }
    try {
      final res = await db.auth.verifyOTP(
        phone: e164,
        token: token.trim(),
        type: OtpType.sms,
      );
      final user = res.user;
      if (user == null) {
        return const ProAuthResult(ok: false, error: 'OTP verification failed.');
      }
      _demoMode = false;
      await _ensureWorkerBaseProfile(
        uid: user.id,
        name: name,
        phone: e164,
      );
      notifyListeners();
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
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
        error: 'Supabase key not embedded — tap "Try Demo Sandbox" to test all features.',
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
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<ProAuthResult> signUpWithEmailPassword({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    final db = _client;
    if (db == null) {
      return const ProAuthResult(
        ok: false,
        error: 'Supabase key not embedded — tap "Try Demo Sandbox" to test all features.',
      );
    }
    try {
      final normalizedPhone = toE164Pakistan(phone) ?? phone.trim();
      final res = await db.auth.signUp(
        email: email.trim(),
        password: password,
        data: {
          'full_name': fullName.trim(),
          'phone': normalizedPhone,
          'requested_role': 'worker',
        },
      );
      if (res.user == null) {
        return const ProAuthResult(ok: false, error: 'Signup failed.');
      }
      if (res.session != null) {
        await _ensureWorkerBaseProfile(
          uid: res.user!.id,
          name: fullName,
          phone: normalizedPhone,
        );
      }
      _demoMode = false;
      notifyListeners();
      return const ProAuthResult(ok: true);
    } catch (e) {
      return ProAuthResult(ok: false, error: e.toString());
    }
  }

  Future<void> _ensureWorkerBaseProfile({
    required String uid,
    String? name,
    String? phone,
  }) async {
    final db = _client;
    if (db == null) return;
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
        .select('*, profile:profiles(full_name, phone)')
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
    if (db == null) return const Stream.empty();
    return db
        .from('job_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'open')
        .map(
          (rows) => rows
              .map(ProJobItem.fromJson)
              .where((j) => tradeFilter == null || j.trade == tradeFilter)
              .toList(),
        );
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
    if (db == null) return;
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
      return;
    }
    final db = _client;
    if (db == null) return;
    await db
        .from('job_requests')
        .update({'worker_progress_pct': pct.clamp(0, 100)}).eq('id', jobId);
  }

  Future<ProAuthResult> completeJob(String jobId) async {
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
      await db.from('job_requests').update({
        'status': 'completed',
        'worker_progress_pct': 100,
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
    if (_demoMode) return;
    final db = _client;
    final uid = _client?.auth.currentUser?.id;
    if (db == null || uid == null) return;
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
