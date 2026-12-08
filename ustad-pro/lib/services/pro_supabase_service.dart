import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';

class ProSupabaseService {
  ProSupabaseService._();
  static final ProSupabaseService instance = ProSupabaseService._();

  SupabaseClient? get _client {
    if (ProConfig.supabaseAnonKey.isEmpty) return null;
    return Supabase.instance.client;
  }

  String? get currentUserId => _client?.auth.currentUser?.id;

  Future<void> initialize() async {
    if (ProConfig.supabaseAnonKey.isEmpty) return;
    await Supabase.initialize(
      url: ProConfig.supabaseUrl,
      anonKey: ProConfig.supabaseAnonKey,
    );
  }

  Future<ProWorkerProfile?> fetchMyWorkerProfile() async {
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return null;
    final data =
        await db.from('worker_profiles').select('*').eq('id', uid).maybeSingle();
    if (data == null) return null;
    return ProWorkerProfile.fromJson(data);
  }

  Stream<List<ProJobItem>> watchOpenJobsForTrade(String trade) {
    final db = _client;
    if (db == null) return const Stream.empty();
    return db
        .from('job_requests')
        .stream(primaryKey: ['id'])
        .eq('status', 'open')
        .map(
          (rows) => rows
              .map(ProJobItem.fromJson)
              .where((j) => j.trade == trade)
              .toList(),
        );
  }

  Future<void> toggleDuty({
    required bool isOnline,
    double? lat,
    double? lng,
  }) async {
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return;
    final patch = <String, dynamic>{
      'is_online': isOnline,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (lat != null && lng != null) {
      patch['lat'] = lat;
      patch['lng'] = lng;
      patch['location'] = 'POINT($lng $lat)';
    }
    await db.from('worker_profiles').update(patch).eq('id', uid);
  }

  Future<void> updateAccountSettings({
    required String fullName,
    required int startingRatePkr,
    required int experienceYears,
    required String bioEn,
  }) async {
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return;
    await db.from('worker_profiles').update({
      'full_name': fullName.trim(),
      'starting_rate_pkr': startingRatePkr,
      'experience_years': experienceYears,
      'bio_en': bioEn.trim(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', uid);
  }

  Future<void> submitBid({
    required String jobId,
    required int amountPkr,
    required int etaMinutes,
    String? note,
  }) async {
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return;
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
  }

  Future<void> verifyStartPin({
    required String jobId,
    required String pin,
  }) async {
    final db = _client;
    if (db == null) return;
    await db.rpc('verify_job_start_pin', params: {
      'p_job_id': jobId,
      'p_pin': pin.trim(),
    });
  }

  Future<void> completeJob(String jobId) async {
    final db = _client;
    if (db == null) return;
    await db.from('job_requests').update({
      'status': 'completed',
      'worker_progress_pct': 100,
      'completed_at': DateTime.now().toIso8601String(),
    }).eq('id', jobId);
  }

  Future<void> submitPassPayment({
    required int planDays,
    required int amountPkr,
    required String walletPhone,
    required String referenceCode,
  }) async {
    final db = _client;
    final uid = currentUserId;
    if (db == null || uid == null) return;
    await db.from('pass_transactions').insert({
      'worker_id': uid,
      'plan_days': planDays,
      'amount_pkr': amountPkr,
      'provider': 'NayaPay',
      'wallet_phone': walletPhone,
      'reference_code': referenceCode,
      'status': 'pending',
    });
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
    await _client?.auth.signOut();
  }
}
