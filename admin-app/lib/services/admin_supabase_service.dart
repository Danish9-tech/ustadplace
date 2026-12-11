import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';

class AdminActionResult {
  final bool ok;
  final String? error;
  final String? message;
  const AdminActionResult({required this.ok, this.error, this.message});
}

class AdminAuthResult {
  final bool ok;
  final bool mfaRequired;
  final String? factorId;
  final String? error;

  const AdminAuthResult({
    required this.ok,
    this.mfaRequired = false,
    this.factorId,
    this.error,
  });
}

class AdminSupabaseService extends ChangeNotifier {
  AdminSupabaseService._();
  static final AdminSupabaseService instance = AdminSupabaseService._();

  bool _initialized = false;
  bool _demoMode = false;
  bool _loading = false;
  String? _lastError;
  DateTime? _lastSyncAt;
  bool _lastQuerySuccess = false;
  final Map<String, String> _sectionErrors = {};
  RealtimeChannel? _channel;
  Timer? _debounce;

  bool get isDemoMode => _demoMode;
  bool get isLoading => _loading;
  String? get lastError => _lastError;
  DateTime? get lastSyncAt => _lastSyncAt;
  bool get lastQuerySuccess => _lastQuerySuccess;
  Map<String, String> get sectionErrors => Map.unmodifiable(_sectionErrors);
  bool get isSupabaseConfigured => AdminConfig.supabaseAnonKey.isNotEmpty;
  bool get isLive => !_demoMode && _initialized && hasAdminSession && _lastQuerySuccess && _sectionErrors.isEmpty;

  SupabaseClient? get _client {
    if (!isSupabaseConfigured || !_initialized) return null;
    return Supabase.instance.client;
  }

  String get adminEmail {
    if (_demoMode) return 'admin@ustadplace.pk (Demo Sandbox)';
    return _client?.auth.currentUser?.email ?? 'Admin';
  }

  bool get hasAdminSession {
    if (_demoMode) return true;
    final user = _client?.auth.currentUser;
    if (user == null) return false;
    final appRole = user.appMetadata['role']?.toString();
    return appRole == 'admin';
  }

  List<AdminWorker> workers = [];
  List<AdminJob> jobs = [];
  List<AdminBid> bids = [];
  List<AdminUserAccount> userAccounts = [];
  List<AdminPassTx> passTransactions = [];
  List<AdminSupportTicket> supportTickets = [];
  List<AdminReview> reviews = [];
  List<AdminZone> zones = [];
  List<AdminAuditItem> auditLogs = [];
  AdminPlatformSettings platformSettings = AdminPlatformSettings.defaults();

  Future<void> initialize() async {
    if (_initialized) return;
    if (!isSupabaseConfigured) {
      _initialized = true;
      _lastError = 'Supabase keys not configured. Set SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define at build time.';
      notifyListeners();
      return;
    }
    await Supabase.initialize(
      url: AdminConfig.supabaseUrl,
      anonKey: AdminConfig.supabaseAnonKey,
    );
    _initialized = true;
    if (hasAdminSession) {
      await refreshSnapshot();
      subscribeRealtime();
    }
  }

  void enterDemoSandbox() {
    _demoMode = true;
    _lastError = null;
    _lastQuerySuccess = true;
    _sectionErrors.clear();
    _seedDemoData();
    notifyListeners();
  }

  Future<AdminAuthResult> signInAdmin({
    required String email,
    required String password,
  }) async {
    if (!isSupabaseConfigured) {
      return const AdminAuthResult(
        ok: false,
        error: 'Supabase keys are not configured in this build. Use Demo Sandbox below.',
      );
    }
    try {
      final client = _client!;
      final res = await client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      final user = res.user;
      if (user == null) {
        return const AdminAuthResult(ok: false, error: 'Sign-in returned no user.');
      }
      final role = user.appMetadata['role']?.toString();
      if (role != 'admin') {
        await client.auth.signOut();
        return const AdminAuthResult(
          ok: false,
          error: 'Access denied: this account does not have admin privileges.',
        );
      }

      final aal = client.auth.mfa.getAuthenticatorAssuranceLevel();
      if (aal.currentLevel != AuthenticatorAssuranceLevels.aal2 &&
          aal.nextLevel == AuthenticatorAssuranceLevels.aal2) {
        final factors = await client.auth.mfa.listFactors();
        final totp = factors.totp.where((f) => f.status == FactorStatus.verified).toList();
        if (totp.isNotEmpty) {
          return AdminAuthResult(
            ok: false,
            mfaRequired: true,
            factorId: totp.first.id,
          );
        }
      }

      _demoMode = false;
      await refreshSnapshot();
      subscribeRealtime();
      _lastQuerySuccess = true;
      return const AdminAuthResult(ok: true);
    } catch (e) {
      return AdminAuthResult(ok: false, error: e.toString());
    }
  }

  Future<AdminAuthResult> verifyMfaCode({
    required String factorId,
    required String code,
  }) async {
    try {
      final client = _client!;
      final challenge = await client.auth.mfa.challenge(factorId: factorId);
      await client.auth.mfa.verify(
        factorId: factorId,
        challengeId: challenge.id,
        code: code.trim(),
      );
      _demoMode = false;
      await refreshSnapshot();
      subscribeRealtime();
      _lastQuerySuccess = true;
      return const AdminAuthResult(ok: true);
    } catch (e) {
      return AdminAuthResult(ok: false, error: e.toString());
    }
  }

  Future<void> signOut() async {
    _unsubscribeRealtime();
    if (!_demoMode && _client != null) {
      await _client!.auth.signOut();
    }
    _demoMode = false;
    notifyListeners();
  }

  Future<String?> resolveStorageUrl(String? rawUrl) async {
    if (rawUrl == null || rawUrl.isEmpty) return null;
    if (!rawUrl.startsWith('storage://')) return rawUrl;
    if (_demoMode || _client == null) return null;
    final withoutScheme = rawUrl.substring('storage://'.length);
    final slashIdx = withoutScheme.indexOf('/');
    if (slashIdx <= 0 || slashIdx >= withoutScheme.length - 1) return null;
    final bucket = withoutScheme.substring(0, slashIdx);
    final objectPath = withoutScheme.substring(slashIdx + 1);
    try {
      return await _client!.storage.from(bucket).createSignedUrl(objectPath, 3600);
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshSnapshot() async {
    if (_demoMode) {
      _lastSyncAt = DateTime.now();
      _lastQuerySuccess = true;
      _lastError = null;
      _sectionErrors.clear();
      notifyListeners();
      return;
    }
    final client = _client;
    if (client == null || !hasAdminSession) {
      _lastError = 'No admin session. Please sign in again.';
      _lastQuerySuccess = false;
      _sectionErrors.clear();
      _loading = false;
      notifyListeners();
      return;
    }

    _loading = true;
    _lastError = null;
    _sectionErrors.clear();
    notifyListeners();

    final workerNameMap = <String, String>{};

    // Load each table independently so one failing table does not blank the others.
    final results = await Future.wait([
      _loadWorkers(client, workerNameMap),
      _loadJobs(client),
      _loadBids(client, workerNameMap),
      _loadProfiles(client),
      _loadPassTransactions(client, workerNameMap),
      _loadSupportTickets(client),
      _loadReviews(client),
      _loadZones(client),
      _loadSettings(client),
      _loadAuditLogs(client),
    ]);

    _lastQuerySuccess = results.every((ok) => ok);
    _lastSyncAt = DateTime.now();
    _loading = false;
    notifyListeners();
  }

  Future<bool> _loadWorkers(SupabaseClient client, Map<String, String> nameMap) async {
    try {
      // worker_profiles has updated_at, NOT created_at — order by updated_at.
      final rows = await client.from('worker_profiles').select('*').order('updated_at', ascending: false);
      final workerRows = rows.cast<Map<String, dynamic>>();
      for (final row in workerRows) {
        nameMap[row['id'].toString()] = row['full_name']?.toString() ?? 'Ustad';
      }
      workers = workerRows.map(_mapWorker).toList();
      return true;
    } catch (e) {
      _sectionErrors['worker_profiles'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadJobs(SupabaseClient client) async {
    try {
      final rows = await client.from('job_requests').select('*').order('created_at', ascending: false);
      jobs = rows.cast<Map<String, dynamic>>().map(_mapJob).toList();
      return true;
    } catch (e) {
      _sectionErrors['job_requests'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadBids(SupabaseClient client, Map<String, String> nameMap) async {
    try {
      final rows = await client.from('job_bids').select('*').order('created_at', ascending: false);
      bids = rows.cast<Map<String, dynamic>>().map((row) {
        final wId = row['worker_id']?.toString() ?? '';
        return AdminBid(
          id: row['id'].toString(),
          jobId: row['job_id']?.toString() ?? '',
          workerId: wId,
          workerName: nameMap[wId] ?? 'Technician',
          amountPkr: (row['amount_pkr'] as num?)?.toInt() ?? 0,
          etaMinutes: (row['eta_minutes'] as num?)?.toInt() ?? 15,
          note: row['note']?.toString() ?? '',
          status: row['status']?.toString() ?? 'pending',
        );
      }).toList();
      return true;
    } catch (e) {
      _sectionErrors['job_bids'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadProfiles(SupabaseClient client) async {
    try {
      final rows = await client.from('profiles').select('*').order('created_at', ascending: false);
      userAccounts = rows.cast<Map<String, dynamic>>().map(_mapUserAccount).toList();
      return true;
    } catch (e) {
      _sectionErrors['profiles'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadPassTransactions(SupabaseClient client, Map<String, String> nameMap) async {
    try {
      final rows = await client.from('pass_transactions').select('*').order('created_at', ascending: false);
      passTransactions = rows.cast<Map<String, dynamic>>().map((row) {
        final wId = row['worker_id']?.toString() ?? '';
        return AdminPassTx(
          id: row['id'].toString(),
          workerId: wId,
          workerName: nameMap[wId] ?? 'Technician',
          amountPkr: (row['amount_pkr'] as num?)?.toInt() ?? 0,
          daysGranted: (row['days_granted'] as num?)?.toInt() ?? 7,
          provider: row['provider']?.toString() ?? 'jazzcash',
          referenceCode: row['reference_code']?.toString() ?? '',
          proofUrl: row['proof_url']?.toString(),
          status: row['status']?.toString() ?? 'pending',
          createdAt: _parseDate(row['created_at']),
        );
      }).toList();
      return true;
    } catch (e) {
      _sectionErrors['pass_transactions'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadSupportTickets(SupabaseClient client) async {
    try {
      final rows = await client.from('support_tickets').select('*').order('created_at', ascending: false);
      supportTickets = rows.cast<Map<String, dynamic>>().map(_mapTicket).toList();
      return true;
    } catch (e) {
      _sectionErrors['support_tickets'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadReviews(SupabaseClient client) async {
    try {
      final rows = await client.from('reviews').select('*').order('created_at', ascending: false);
      reviews = rows.cast<Map<String, dynamic>>().map(_mapReview).toList();
      return true;
    } catch (e) {
      _sectionErrors['reviews'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadZones(SupabaseClient client) async {
    try {
      final rows = await client.from('neighborhood_zones').select('*').order('name_en', ascending: true);
      zones = rows.cast<Map<String, dynamic>>().map(_mapZone).toList();
      return true;
    } catch (e) {
      _sectionErrors['neighborhood_zones'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadSettings(SupabaseClient client) async {
    try {
      final row = await client.from('platform_settings').select('*').eq('id', 'default').maybeSingle();
      if (row != null) {
        platformSettings = _mapSettings(row);
      }
      return true;
    } catch (e) {
      _sectionErrors['platform_settings'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadAuditLogs(SupabaseClient client) async {
    try {
      final rows = await client
          .from('admin_audit_logs')
          .select('*')
          .order('created_at', ascending: false)
          .limit(40);
      auditLogs = rows.cast<Map<String, dynamic>>().map(_mapAudit).toList();
      return true;
    } catch (e) {
      _sectionErrors['admin_audit_logs'] = e.toString();
      return false;
    }
  }

  void subscribeRealtime() {
    if (_demoMode || _client == null || _channel != null) return;
    final client = _client!;
    void triggerSync(PostgresChangePayload _) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 350), refreshSnapshot);
    }

    _channel = client
        .channel('admin-app-realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'worker_profiles',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'job_requests',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'pass_transactions',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'support_tickets',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'platform_settings',
          callback: triggerSync,
        )
        .subscribe();
  }

  void _unsubscribeRealtime() {
    _debounce?.cancel();
    if (_channel != null && _client != null) {
      _client!.removeChannel(_channel!);
    }
    _channel = null;
  }

  Future<AdminActionResult> reviewKyc({
    required String workerId,
    required bool approve,
    String? reason,
  }) async {
    final status = approve ? 'verified' : 'rejected';
    if (_demoMode) {
      workers = workers.map((w) {
        if (w.id != workerId) return w;
        return w.copyWith(
          kycStatus: status,
          kycRejectionReason: approve ? null : (reason ?? 'Incomplete CNIC photo'),
          passExpiresAt: approve && w.passDaysRemaining == 0
              ? DateTime.now().add(Duration(days: platformSettings.trialPassDays))
              : w.passExpiresAt,
        );
      }).toList();
      _prependDemoAudit(approve ? 'kyc_approve' : 'kyc_reject', workerId, reason ?? status);
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: approve
            ? 'KYC verified + ${platformSettings.trialPassDays}-day free pass granted.'
            : 'KYC rejected.',
      );
    }
    try {
      await _client!.rpc('admin_review_worker_kyc', params: {
        'p_worker_id': workerId,
        'p_status': status,
        'p_note': reason,
      });
      await refreshSnapshot();
      return AdminActionResult(
        ok: true,
        message: approve ? 'Technician verified.' : 'KYC rejected.',
      );
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> setWorkerSuspension({
    required String workerId,
    required bool suspended,
    String? reason,
  }) async {
    if (_demoMode) {
      workers = workers
          .map((w) => w.id == workerId
              ? w.copyWith(
                  isSuspended: suspended,
                  isOnline: suspended ? false : w.isOnline,
                  suspensionReason: suspended ? (reason ?? 'Policy violation') : null,
                )
              : w)
          .toList();
      _prependDemoAudit(suspended ? 'worker_suspend' : 'worker_reinstate', workerId, reason ?? '');
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: suspended ? 'Technician suspended.' : 'Technician reinstated.',
      );
    }
    try {
      await _client!.rpc('admin_set_worker_suspension', params: {
        'p_worker_id': workerId,
        'p_suspended': suspended,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return AdminActionResult(
        ok: true,
        message: suspended ? 'Technician suspended.' : 'Technician reinstated.',
      );
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> grantPass({
    required String workerId,
    required int days,
    String provider = 'admin_grant',
  }) async {
    if (_demoMode) {
      workers = workers.map((w) {
        if (w.id != workerId) return w;
        final base = w.passExpiresAt != null && w.passExpiresAt!.isAfter(DateTime.now())
            ? w.passExpiresAt!
            : DateTime.now();
        return w.copyWith(passExpiresAt: base.add(Duration(days: days)));
      }).toList();
      _prependDemoAudit('pass_grant', workerId, '+$days days');
      notifyListeners();
      return AdminActionResult(ok: true, message: 'Granted +$days days Zero-Cut Pass.');
    }
    try {
      await _client!.rpc('admin_grant_worker_pass', params: {
        'p_worker_id': workerId,
        'p_days': days,
        'p_provider': provider,
        'p_reference': 'ADMIN-${DateTime.now().millisecondsSinceEpoch}',
      });
      await refreshSnapshot();
      return AdminActionResult(ok: true, message: 'Granted +$days days Zero-Cut Pass.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> updateWorkerDetails({
    required String workerId,
    required String fullName,
    required String trade,
    required int startingRatePkr,
    required int experienceYears,
    required String neighborhoodId,
    required bool isOnline,
    required String bioEn,
  }) async {
    if (_demoMode) {
      workers = workers
          .map((w) => w.id == workerId
              ? w.copyWith(
                  fullName: fullName,
                  trade: trade,
                  startingRatePkr: startingRatePkr,
                  experienceYears: experienceYears,
                  neighborhoodId: neighborhoodId,
                  isOnline: isOnline,
                  bioEn: bioEn,
                )
              : w)
          .toList();
      _prependDemoAudit('worker_update_details', workerId, '$fullName • $trade');
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Technician details updated.');
    }
    try {
      await _client!.rpc('admin_update_worker_details', params: {
        'p_worker_id': workerId,
        'p_full_name': fullName,
        'p_trade': trade,
        'p_starting_rate_pkr': startingRatePkr,
        'p_experience_years': experienceYears,
        'p_neighborhood_id': neighborhoodId,
        'p_is_online': isOnline,
        'p_bio_en': bioEn,
      });
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Technician details updated.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> verifyPassTx({
    required String txId,
    required bool approve,
    String? note,
  }) async {
    if (_demoMode) {
      AdminPassTx? tx;
      passTransactions = passTransactions.map((t) {
        if (t.id != txId) return t;
        tx = t.copyWith(status: approve ? 'verified' : 'rejected');
        return tx!;
      }).toList();
      if (approve && tx != null) {
        await grantPass(workerId: tx!.workerId, days: tx!.daysGranted, provider: tx!.provider);
      }
      _prependDemoAudit(approve ? 'pass_verify' : 'pass_reject', txId, note ?? '');
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: approve ? 'Pass verified & activated.' : 'Pass receipt rejected.',
      );
    }
    try {
      await _client!.rpc('admin_verify_pass_transaction', params: {
        'p_tx_id': txId,
        'p_approve': approve,
        'p_note': note,
      });
      await refreshSnapshot();
      return AdminActionResult(
        ok: true,
        message: approve ? 'Pass verified & activated.' : 'Pass receipt rejected.',
      );
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> overrideJob({
    required String jobId,
    required String action,
    String? workerId,
    String? reason,
  }) async {
    if (_demoMode) {
      jobs = jobs.map((j) {
        if (j.id != jobId) return j;
        if (action == 'cancel') return j.copyWith(status: 'cancelled');
        if (action == 'force_complete') return j.copyWith(status: 'completed', finalPricePkr: j.offerPricePkr);
        if (action == 'reassign') {
          return j.copyWith(status: 'assigned', assignedWorkerId: workerId);
        }
        return j;
      }).toList();
      _prependDemoAudit('job_override_$action', jobId, reason ?? workerId ?? '');
      notifyListeners();
      return AdminActionResult(ok: true, message: 'Job updated ($action).');
    }
    try {
      await _client!.rpc('admin_override_job', params: {
        'p_job_id': jobId,
        'p_action': action,
        'p_worker_id': workerId,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return AdminActionResult(ok: true, message: 'Job updated ($action).');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> resolveTicket({
    required String ticketId,
    required String status,
    required String adminNote,
  }) async {
    if (_demoMode) {
      supportTickets = supportTickets
          .map((t) => t.id == ticketId ? t.copyWith(status: status, adminNote: adminNote) : t)
          .toList();
      _prependDemoAudit('ticket_update', ticketId, '$status • $adminNote');
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Support ticket updated.');
    }
    try {
      await _client!.from('support_tickets').update({
        'status': status,
        'admin_note': adminNote,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', ticketId);
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Support ticket updated.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> deleteReview({
    required String reviewId,
    required String reason,
  }) async {
    if (_demoMode) {
      reviews = reviews.where((r) => r.id != reviewId).toList();
      _prependDemoAudit('review_delete', reviewId, reason);
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Review removed.');
    }
    try {
      await _client!.rpc('admin_delete_review', params: {
        'p_review_id': reviewId,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Review removed.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> upsertZone(AdminZone zone) async {
    if (_demoMode) {
      final exists = zones.any((z) => z.id == zone.id);
      if (exists) {
        zones = zones.map((z) => z.id == zone.id ? zone : z).toList();
      } else {
        zones = [...zones, zone];
      }
      _prependDemoAudit('zone_upsert', zone.id, '${zone.nameEn} • ${zone.surgeMultiplier}x');
      notifyListeners();
      return AdminActionResult(ok: true, message: '${zone.nameEn} saved.');
    }
    try {
      await _client!.rpc('admin_upsert_zone', params: {
        'p_id': zone.id,
        'p_name_en': zone.nameEn,
        'p_name_ur': zone.nameUr,
        'p_zone': zone.zone,
        'p_lat': zone.lat,
        'p_lng': zone.lng,
        'p_is_active': zone.isActive,
        'p_surge_multiplier': zone.surgeMultiplier,
      });
      await refreshSnapshot();
      return AdminActionResult(ok: true, message: '${zone.nameEn} saved.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> updatePlatformSettings(AdminPlatformSettings next) async {
    if (_demoMode) {
      platformSettings = next;
      _prependDemoAudit(
        'platform_settings_update',
        'default',
        'Dispatch=${next.autoDispatchEnabled ? "On" : "Off"} • Maint=${next.maintenanceMode ? "On" : "Off"}',
      );
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Platform controls updated.');
    }
    try {
      await _client!.rpc('admin_update_platform_settings', params: {
        'p_auto_dispatch_enabled': next.autoDispatchEnabled,
        'p_dispatch_turn_seconds': next.dispatchTurnSeconds,
        'p_require_kyc_for_bidding': next.requireKycForBidding,
        'p_require_pass_for_bidding': next.requirePassForBidding,
        'p_maintenance_mode': next.maintenanceMode,
        'p_weekly_pass_price_pkr': next.weeklyPassPricePkr,
        'p_monthly_pass_price_pkr': next.monthlyPassPricePkr,
        'p_trial_pass_days': next.trialPassDays,
        'p_pilot_banner_text': next.pilotBannerText,
        'p_nayapay_number': next.nayapayNumber,
        'p_support_whatsapp': next.supportWhatsapp,
      });
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Platform controls updated.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  void _prependDemoAudit(String action, String target, String detail) {
    auditLogs = [
      AdminAuditItem(
        id: 'audit-${DateTime.now().millisecondsSinceEpoch}',
        actorName: 'Danish Admin',
        action: action,
        targetLabel: target,
        detail: detail,
        createdAt: DateTime.now(),
      ),
      ...auditLogs,
    ];
  }

  AdminWorker _mapWorker(Map<String, dynamic> r) => AdminWorker(
        id: r['id'].toString(),
        fullName: r['full_name']?.toString() ?? 'Ustad',
        fullNameUr: r['full_name_ur']?.toString() ?? '',
        phone: r['phone']?.toString() ?? '',
        trade: r['trade']?.toString() ?? 'electrician',
        experienceYears: (r['experience_years'] as num?)?.toInt() ?? 1,
        cnicNumber: r['cnic_number']?.toString() ?? '',
        kycStatus: r['kyc_status']?.toString() ?? 'pending',
        kycFrontUrl: r['kyc_front_url']?.toString(),
        kycBackUrl: r['kyc_back_url']?.toString(),
        kycSelfieUrl: r['kyc_selfie_url']?.toString(),
        kycRejectionReason: r['kyc_rejection_reason']?.toString(),
        isOnline: (r['is_online'] as bool?) ?? false,
        isBusy: (r['is_busy'] as bool?) ?? false,
        isSuspended: (r['is_suspended'] as bool?) ?? false,
        suspensionReason: r['suspension_reason']?.toString(),
        rating: (r['rating'] as num?)?.toDouble() ?? 5.0,
        reviewCount: (r['review_count'] as num?)?.toInt() ?? 0,
        completedJobs: (r['completed_jobs'] as num?)?.toInt() ?? 0,
        startingRatePkr: (r['starting_rate_pkr'] as num?)?.toInt() ?? 700,
        neighborhoodId: r['neighborhood_id']?.toString() ?? 'johar-7',
        lat: (r['lat'] as num?)?.toDouble() ?? AdminConfig.defaultCenterLat,
        lng: (r['lng'] as num?)?.toDouble() ?? AdminConfig.defaultCenterLng,
        passExpiresAt: r['pass_expires_at'] != null
            ? DateTime.tryParse(r['pass_expires_at'].toString())
            : null,
        bioEn: r['bio_en']?.toString() ?? '',
      );

  AdminJob _mapJob(Map<String, dynamic> r) => AdminJob(
        id: r['id'].toString(),
        customerName: r['customer_name']?.toString() ?? 'Customer',
        customerPhone: r['customer_phone']?.toString() ?? '',
        trade: r['trade']?.toString() ?? 'electrician',
        titleEn: r['title_en']?.toString() ?? 'Repair Request',
        description: r['description']?.toString() ?? '',
        urgency: r['urgency']?.toString() ?? 'today',
        neighborhoodId: r['neighborhood_id']?.toString() ?? 'johar-7',
        addressNote: r['address_note']?.toString() ?? '',
        offerPricePkr: (r['offer_price_pkr'] as num?)?.toInt() ?? 0,
        finalPricePkr: (r['final_price_pkr'] as num?)?.toInt(),
        status: r['status']?.toString() ?? 'open',
        assignedWorkerId: r['assigned_worker_id']?.toString(),
        startPin: r['start_pin']?.toString(),
        createdAt: _parseDate(r['created_at']),
      );

  AdminUserAccount _mapUserAccount(Map<String, dynamic> r) => AdminUserAccount(
        id: r['id'].toString(),
        fullName: r['full_name']?.toString() ?? 'User',
        phone: r['phone']?.toString() ?? '',
        role: r['role']?.toString() ?? 'customer',
        neighborhoodId: r['neighborhood_id']?.toString() ?? 'johar-7',
        language: r['language']?.toString() ?? 'en',
        createdAt: _parseDate(r['created_at']),
      );

  AdminSupportTicket _mapTicket(Map<String, dynamic> r) => AdminSupportTicket(
        id: r['id'].toString(),
        reporterName: r['reporter_name']?.toString() ?? 'User',
        reporterRole: r['reporter_role']?.toString() ?? 'customer',
        priority: r['priority']?.toString() ?? 'normal',
        category: r['category']?.toString() ?? 'general',
        subject: r['subject']?.toString() ?? 'Support Ticket',
        description: r['description']?.toString() ?? '',
        status: r['status']?.toString() ?? 'open',
        adminNote: r['admin_note']?.toString(),
        createdAt: _parseDate(r['created_at']),
      );

  AdminReview _mapReview(Map<String, dynamic> r) => AdminReview(
        id: r['id'].toString(),
        workerId: r['worker_id']?.toString() ?? '',
        customerName: r['customer_name']?.toString() ?? 'Customer',
        rating: (r['rating'] as num?)?.toInt() ?? 5,
        comment: r['comment']?.toString() ?? '',
        createdAt: _parseDate(r['created_at']),
      );

  AdminZone _mapZone(Map<String, dynamic> r) => AdminZone(
        id: r['id'].toString(),
        nameEn: r['name_en']?.toString() ?? '',
        nameUr: r['name_ur']?.toString() ?? '',
        zone: r['zone']?.toString() ?? '',
        lat: (r['lat'] as num?)?.toDouble() ?? AdminConfig.defaultCenterLat,
        lng: (r['lng'] as num?)?.toDouble() ?? AdminConfig.defaultCenterLng,
        isActive: (r['is_active'] as bool?) ?? true,
        surgeMultiplier: (r['surge_multiplier'] as num?)?.toDouble() ?? 1.0,
      );

  AdminPlatformSettings _mapSettings(Map<String, dynamic> r) => AdminPlatformSettings(
        autoDispatchEnabled: (r['auto_dispatch_enabled'] as bool?) ?? true,
        dispatchTurnSeconds: (r['dispatch_turn_seconds'] as num?)?.toInt() ?? 10,
        requireKycForBidding: (r['require_kyc_for_bidding'] as bool?) ?? true,
        requirePassForBidding: (r['require_pass_for_bidding'] as bool?) ?? true,
        maintenanceMode: (r['maintenance_mode'] as bool?) ?? false,
        weeklyPassPricePkr: (r['weekly_pass_price_pkr'] as num?)?.toInt() ?? 250,
        monthlyPassPricePkr: (r['monthly_pass_price_pkr'] as num?)?.toInt() ?? 800,
        trialPassDays: (r['trial_pass_days'] as num?)?.toInt() ?? 30,
        pilotBannerText: r['pilot_banner_text']?.toString() ?? '',
        nayapayNumber: r['nayapay_number']?.toString() ?? '',
        supportWhatsapp: r['support_whatsapp']?.toString() ?? '',
      );

  AdminAuditItem _mapAudit(Map<String, dynamic> r) => AdminAuditItem(
        id: r['id'].toString(),
        actorName: r['actor_name']?.toString() ?? 'Admin',
        action: r['action']?.toString() ?? '',
        targetLabel: r['target_label']?.toString() ?? r['target_id']?.toString() ?? '',
        detail: r['detail']?.toString() ?? '',
        createdAt: _parseDate(r['created_at']),
      );

  DateTime _parseDate(dynamic v) {
    if (v == null) return DateTime.now();
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }

  void _seedDemoData() {
    platformSettings = AdminPlatformSettings.defaults();
    workers = [
      AdminWorker(
        id: 'w-demo-1',
        fullName: 'Ansar Ahmed',
        phone: '+92 336 2377416',
        trade: 'electrician',
        experienceYears: 6,
        cnicNumber: '42101-7482910-1',
        kycStatus: 'verified',
        isOnline: true,
        isSuspended: false,
        rating: 4.94,
        reviewCount: 38,
        completedJobs: 42,
        startingRatePkr: 700,
        neighborhoodId: 'johar-7',
        lat: 24.9225,
        lng: 67.1294,
        passExpiresAt: DateTime.now().add(const Duration(days: 22)),
        bioEn: 'UPS, main breaker panel & split AC wiring specialist.',
      ),
      const AdminWorker(
        id: 'w-demo-2',
        fullName: 'Kamran Plumber',
        phone: '+92 300 4419820',
        trade: 'plumber',
        experienceYears: 4,
        cnicNumber: '42201-5920144-3',
        kycStatus: 'pending',
        isOnline: false,
        isSuspended: false,
        rating: 4.80,
        reviewCount: 12,
        completedJobs: 14,
        startingRatePkr: 800,
        neighborhoodId: 'johar-13',
        lat: 24.9148,
        lng: 67.1245,
        bioEn: 'Motor pump, concealed geyser pipework & tank float repairs.',
      ),
    ];
    jobs = [
      AdminJob(
        id: 'job-demo-101',
        customerName: 'Bilal Raza',
        customerPhone: '+92 301 8219402',
        trade: 'electrician',
        titleEn: 'UPS Inverter Tripping Main Breaker',
        description: 'DB board trips whenever UPS shifts to battery.',
        urgency: 'emergency',
        neighborhoodId: 'johar-7',
        addressNote: 'Street 4, Block 7',
        offerPricePkr: 1500,
        status: 'open',
        startPin: '4921',
        createdAt: DateTime.now().subtract(const Duration(minutes: 6)),
      ),
      AdminJob(
        id: 'job-demo-102',
        customerName: 'Ayesha Siddiqui',
        customerPhone: '+92 321 2948112',
        trade: 'ac_tech',
        titleEn: 'Split AC Gas Top-up & Wash',
        description: '1.5 ton inverter cooling dropped.',
        urgency: 'today',
        neighborhoodId: 'johar-10',
        addressNote: 'Apt 3B, Block 10',
        offerPricePkr: 2400,
        finalPricePkr: 2400,
        status: 'assigned',
        assignedWorkerId: 'w-demo-1',
        startPin: '7834',
        createdAt: DateTime.now().subtract(const Duration(minutes: 25)),
      ),
    ];
    bids = const [
      AdminBid(
        id: 'bid-demo-1',
        jobId: 'job-demo-101',
        workerId: 'w-demo-1',
        workerName: 'Ansar Ahmed',
        amountPkr: 1450,
        etaMinutes: 9,
        note: 'On motorbike nearby, can diagnose DB & UPS changeover.',
        status: 'pending',
      ),
    ];
    userAccounts = [
      AdminUserAccount(
        id: 'u-demo-1',
        fullName: 'Bilal Raza',
        phone: '+92 301 8219402',
        role: 'customer',
        neighborhoodId: 'johar-7',
        language: 'en',
        createdAt: DateTime.now().subtract(const Duration(days: 12)),
      ),
      AdminUserAccount(
        id: 'u-demo-2',
        fullName: 'Ansar Ahmed',
        phone: '+92 336 2377416',
        role: 'worker',
        neighborhoodId: 'johar-7',
        language: 'ur',
        createdAt: DateTime.now().subtract(const Duration(days: 18)),
      ),
    ];
    passTransactions = [
      AdminPassTx(
        id: 'tx-demo-1',
        workerId: 'w-demo-1',
        workerName: 'Ansar Ahmed',
        amountPkr: 800,
        daysGranted: 30,
        provider: 'jazzcash',
        referenceCode: 'TID-88492014',
        status: 'pending',
        createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
      ),
    ];
    supportTickets = [
      AdminSupportTicket(
        id: 'tic-demo-1',
        reporterName: 'Ayesha Siddiqui',
        reporterRole: 'customer',
        priority: 'sos',
        category: 'safety',
        subject: 'Confirm ETA before technician arrives',
        description: 'Requesting live check-in confirmation for Apt 3B.',
        status: 'open',
        createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
      ),
    ];
    reviews = [
      AdminReview(
        id: 'rev-demo-1',
        workerId: 'w-demo-1',
        customerName: 'Bilal Raza',
        rating: 5,
        comment: 'Fixed UPS changeover neatly within 25 minutes.',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
    zones = const [
      AdminZone(
        id: 'johar-7',
        nameEn: 'Pilot Sector A • Block 7',
        nameUr: 'بلاک 7',
        zone: 'Pilot Launch',
        lat: 24.9225,
        lng: 67.1294,
        isActive: true,
        surgeMultiplier: 1.0,
      ),
      AdminZone(
        id: 'johar-13',
        nameEn: 'Pilot Sector B • Block 13',
        nameUr: 'بلاک 13',
        zone: 'Pilot Launch',
        lat: 24.9148,
        lng: 67.1245,
        isActive: true,
        surgeMultiplier: 1.15,
      ),
      AdminZone(
        id: 'clifton-2',
        nameEn: 'City Expansion • Clifton',
        nameUr: 'کلفٹن',
        zone: 'Karachi South',
        lat: 24.8138,
        lng: 67.0299,
        isActive: false,
        surgeMultiplier: 1.0,
      ),
    ];
    auditLogs = [
      AdminAuditItem(
        id: 'audit-1',
        actorName: 'Danish Admin',
        action: 'system_boot',
        targetLabel: 'UstadPlace Command',
        detail: 'Demo Sandbox ready for Customer & Pro testing',
        createdAt: DateTime.now(),
      ),
    ];
  }
}
