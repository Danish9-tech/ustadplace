import 'dart:async';
import 'dart:convert';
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

class CustomerSupabaseService {
  CustomerSupabaseService._();
  static final CustomerSupabaseService instance = CustomerSupabaseService._();

  final Map<String, StreamController<List<JobBid>>> _demoBidStreams = {};
  final Map<String, List<JobBid>> _demoBidsByJob = {};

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

  String? get currentUserId => _client?.auth.currentUser?.id;

  bool get _isSandbox => _client == null || currentUserId == null;

  Future<void> initialize() async {
    if (AppConfig.supabaseAnonKey.isEmpty) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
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
    final db = _client;
    if (db == null) return _fallbackWorkers;
    try {
      final rows = await db
          .from('worker_profiles')
          .select('*')
          .eq('kyc_status', 'verified')
          .eq('is_suspended', false);
      final mapped = (rows as List)
          .map((e) => WorkerProfile.fromJson(e as Map<String, dynamic>))
          .toList();
      return mapped.isEmpty ? _fallbackWorkers : mapped;
    } catch (_) {
      return _fallbackWorkers;
    }
  }

  Future<void> registerPushToken({
    required String token,
    required String platform,
  }) async {
    final db = _client;
    final uid = currentUserId;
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

    // Offline/GitHub Pages sandbox fallback estimator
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

    final inserted = await db
        .from('job_requests')
        .insert({
          'customer_id': uid,
          'customer_name':
              _client?.auth.currentUser?.userMetadata?['full_name'] ??
                  'Homeowner',
          'customer_phone': _client?.auth.currentUser?.phone ?? '+92 300-0000000',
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

  Future<void> completeAndReview({
    required String jobId,
    required String workerId,
    required int rating,
    required String comment,
  }) async {
    if (jobId.startsWith('demo-job-') || _isSandbox) return;
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return;
    await db.from('job_requests').update({
      'status': 'completed',
      'worker_progress_pct': 100,
      'completed_at': DateTime.now().toIso8601String(),
    }).eq('id', jobId);

    await db.from('reviews').insert({
      'job_id': jobId,
      'worker_id': workerId,
      'customer_id': uid,
      'customer_name': 'Verified Homeowner',
      'rating': rating,
      'tags': ['On Time', 'Fair Price'],
      'comment': comment,
    });
  }
}
