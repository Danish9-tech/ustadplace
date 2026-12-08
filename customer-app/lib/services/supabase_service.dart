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

  SupabaseClient? get _client {
    if (AppConfig.supabaseAnonKey.isEmpty) return null;
    return Supabase.instance.client;
  }

  String? get currentUserId => _client?.auth.currentUser?.id;

  Future<void> initialize() async {
    if (AppConfig.supabaseAnonKey.isEmpty) return;
    await Supabase.initialize(
      url: AppConfig.supabaseUrl,
      anonKey: AppConfig.supabaseAnonKey,
    );
  }

  Future<List<NeighborhoodZone>> fetchZones() async {
    final db = _client;
    if (db == null) return const [];
    final rows = await db
        .from('neighborhood_zones')
        .select('id, name_en, name_ur, lat, lng')
        .eq('is_active', true)
        .order('id');
    return (rows as List)
        .map((e) => NeighborhoodZone.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<WorkerProfile>> fetchVerifiedWorkers() async {
    final db = _client;
    if (db == null) return const [];
    final rows = await db
        .from('worker_profiles')
        .select('*')
        .eq('kyc_status', 'verified')
        .eq('is_suspended', false);
    return (rows as List)
        .map((e) => WorkerProfile.fromJson(e as Map<String, dynamic>))
        .toList();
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
    final headers = <String, String>{'Content-Type': 'application/json'};
    final token = _client?.auth.currentSession?.accessToken;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/api/analyze-job'),
      headers: headers,
      body: jsonEncode({
        if (text != null && text.isNotEmpty) 'text': text,
        if (audioBase64 != null && audioBase64.isNotEmpty)
          'audioBase64': audioBase64,
        if (audioMimeType != null) 'audioMimeType': audioMimeType,
        if (neighborhood != null) 'neighborhood': neighborhood,
      }),
    );

    if (response.statusCode >= 400) {
      throw Exception('AI estimator failed (${response.statusCode})');
    }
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
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return null;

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
          'location': 'POINT($lng $lat)',
          'offer_price_pkr': offerPricePkr,
          'direct_worker_id': directWorkerId,
          'status': 'open',
        })
        .select('*')
        .single();

    final job = JobRequest.fromJson(inserted);

    // Notify backend sequential Yango dispatch trigger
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
