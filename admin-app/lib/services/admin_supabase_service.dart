import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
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
  Timer? _pollTimer;

  bool get isDemoMode => _demoMode;
  bool get isLoading => _loading;
  String? get lastError => _lastError;
  DateTime? get lastSyncAt => _lastSyncAt;
  bool get lastQuerySuccess => _lastQuerySuccess;
  Map<String, String> get sectionErrors => Map.unmodifiable(_sectionErrors);
  bool get isSupabaseConfigured => AdminConfig.supabaseAnonKey.isNotEmpty;
  bool get isLive =>
      !_demoMode &&
      _initialized &&
      hasAdminSession &&
      _lastQuerySuccess &&
      _sectionErrors.isEmpty;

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
  List<AdminNote> adminNotes = [];
  List<AdminBroadcast> broadcasts = [];
  List<AdminZone> zones = [];
  List<AdminAuditItem> auditLogs = [];
  List<AdminAuditItem> liveActivity = [];
  AdminPlatformSettings platformSettings = AdminPlatformSettings.defaults();
  final Map<String, bool> _persistedWorkerOnline = {};
  bool _cacheLoaded = false;
  String? latestDutyBanner;

  void clearDutyBanner() {
    latestDutyBanner = null;
  }

  List<AdminUserAccount> get customers =>
      userAccounts.where((u) => u.role == 'customer').toList();

  List<AdminUserAccount> get adminUsers =>
      userAccounts.where((u) => u.role == 'admin').toList();

  Future<void> initialize() async {
    if (_initialized) return;
    if (!isSupabaseConfigured) {
      _initialized = true;
      _lastError =
          'Supabase keys not configured. Set SUPABASE_URL and SUPABASE_ANON_KEY via --dart-define at build time.';
      notifyListeners();
      return;
    }
    await Supabase.initialize(
      url: AdminConfig.supabaseUrl,
      anonKey: AdminConfig.supabaseAnonKey,
    );
    _initialized = true;
    await _loadDutyCache();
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
        error:
            'Supabase keys are not configured in this build. Use Demo Sandbox below.',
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
        final totp =
            factors.totp.where((f) => f.status == FactorStatus.verified).toList();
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

  Future<String?> resolveStorageUrl(
    String? rawUrl, {
    String defaultBucket = 'kyc-documents',
  }) async {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final clean = rawUrl.trim();
    if (clean.startsWith('http://') || clean.startsWith('https://')) {
      return clean;
    }
    if (_demoMode || _client == null) return null;

    String bucket = defaultBucket;
    String objectPath = clean;
    if (clean.startsWith('storage://')) {
      final withoutScheme = clean.substring('storage://'.length);
      final slashIdx = withoutScheme.indexOf('/');
      if (slashIdx <= 0 || slashIdx >= withoutScheme.length - 1) return null;
      bucket = withoutScheme.substring(0, slashIdx);
      objectPath = withoutScheme.substring(slashIdx + 1);
    } else if (clean.startsWith('kyc-documents/') ||
        clean.startsWith('job-media/')) {
      final slashIdx = clean.indexOf('/');
      bucket = clean.substring(0, slashIdx);
      objectPath = clean.substring(slashIdx + 1);
    }

    try {
      return await _client!.storage.from(bucket).createSignedUrl(objectPath, 300);
    } catch (_) {
      return null;
    }
  }

  Future<void> refreshSnapshot({bool silent = false}) async {
    if (_demoMode) {
      _lastSyncAt = DateTime.now();
      _lastQuerySuccess = true;
      _lastError = null;
      _sectionErrors.clear();
      notifyListeners();
      return;
    }
    if (_loading) return;
    final client = _client;
    if (client == null || !hasAdminSession) {
      _lastError = 'No admin session. Please sign in again.';
      _lastQuerySuccess = false;
      _sectionErrors.clear();
      _loading = false;
      notifyListeners();
      return;
    }

    final prevWorkersById = {for (final w in workers) w.id: w};
    final prevJobsById = {for (final j in jobs) j.id: j};
    final prevPassesById = {for (final p in passTransactions) p.id: p};
    final prevTicketsById = {for (final t in supportTickets) t.id: t};

    _loading = true;
    _lastError = null;
    _sectionErrors.clear();
    if (!silent) notifyListeners();

    final profileMap = <String, Map<String, dynamic>>{};
    final workerRowList = <Map<String, dynamic>>[];

    final results = await Future.wait([
      _loadProfiles(client, profileMap),
      _loadWorkersRaw(client, workerRowList),
      _loadJobs(client),
      _loadBidsRaw(client),
      _loadPassTxRaw(client),
      _loadSupportTicketsRaw(client),
      _loadReviews(client),
      _loadZones(client),
      _loadSettings(client),
      _loadAuditLogsRaw(client),
      _loadAdminNotesRaw(client),
      _loadBroadcastsRaw(client),
    ]);

    // Merge profile names/phones into workers, passes, tickets, bids, notes, broadcasts, audit logs
    final nameById = <String, String>{};
    final phoneById = <String, String>{};
    for (final entry in profileMap.entries) {
      final p = entry.value;
      final name = p['full_name']?.toString().trim() ?? '';
      final phone = p['phone']?.toString().trim() ?? '';
      if (name.isNotEmpty) {
        nameById[entry.key] = name;
      } else if (phone.isNotEmpty) {
        nameById[entry.key] = phone;
      }
      if (phone.isNotEmpty) {
        phoneById[entry.key] = phone;
      }
    }

    if (results[1]) {
      workers = workerRowList.map((r) {
        final id = r['id'].toString();
        return _mapWorker(r, nameById[id], phoneById[id]);
      }).toList();
    }

    final workerById = <String, AdminWorker>{
      for (final w in workers) w.id: w,
    };

    if (results[3]) {
      bids = _rawBids.map((row) {
        final wId = row['worker_id']?.toString() ?? '';
        final wName = workerById[wId]?.fullName ?? nameById[wId] ?? phoneById[wId] ?? wId;
        return AdminBid(
          id: row['id'].toString(),
          jobId: row['job_id']?.toString() ?? '',
          workerId: wId,
          workerName: wName,
          amountPkr: (row['amount_pkr'] as num?)?.toInt() ?? 0,
          etaMinutes: (row['eta_minutes'] as num?)?.toInt() ?? 15,
          note: row['note']?.toString() ?? '',
          status: row['status']?.toString() ?? 'pending',
        );
      }).toList();
    }

    // Resolve accepted bid final price onto jobs
    final bidById = <String, AdminBid>{for (final b in bids) b.id: b};
    if (results[2]) {
      jobs = jobs.map((j) {
        if (j.acceptedBidId != null && bidById.containsKey(j.acceptedBidId)) {
          return j.copyWith(finalPricePkr: bidById[j.acceptedBidId]!.amountPkr);
        }
        return j;
      }).toList();
    }

    if (results[4]) {
      passTransactions = _rawPassTxs.map((row) {
        final wId = row['worker_id']?.toString() ?? '';
        final worker = workerById[wId];
        final wName = worker?.fullName ?? nameById[wId] ?? phoneById[wId] ?? wId;
        return AdminPassTx(
          id: row['id'].toString(),
          workerId: wId,
          workerName: wName,
          workerPassExpiresAt: worker?.passExpiresAt,
          amountPkr: (row['amount_pkr'] as num?)?.toInt() ?? 0,
          planDays: (row['plan_days'] as num?)?.toInt() ?? 7,
          provider: row['provider']?.toString() ?? 'jazzcash',
          walletPhone: row['wallet_phone']?.toString() ?? '',
          referenceCode: row['reference_code']?.toString() ?? '',
          proofUrl: row['proof_url']?.toString(),
          note: row['note']?.toString(),
          status: row['status']?.toString() ?? 'pending',
          createdAt: _parseDate(row['created_at']),
          verifiedAt: row['verified_at'] != null
              ? DateTime.tryParse(row['verified_at'].toString())
              : null,
        );
      }).toList();
    }

    if (results[5]) {
      supportTickets = _rawTickets.map((row) {
        final rId = row['reporter_id']?.toString() ?? '';
        final rName = nameById[rId] ?? phoneById[rId] ?? rId;
        return _mapTicket(row, rName);
      }).toList();
    }

    if (results[9]) {
      auditLogs = _rawAuditLogs.map((row) {
        final actorId = row['actor_id']?.toString() ?? '';
        final actorName = nameById[actorId] ?? phoneById[actorId] ?? 'Admin';
        return _mapAudit(row, actorName);
      }).toList();
    }

    if (results[10]) {
      adminNotes = _rawNotes.map((row) {
        final authorId = row['author_id']?.toString() ?? '';
        final authorName = nameById[authorId] ?? phoneById[authorId] ?? 'Admin';
        return AdminNote(
          id: row['id'].toString(),
          entityType: row['entity_type']?.toString() ?? '',
          entityId: row['entity_id']?.toString() ?? '',
          authorId: authorId,
          authorName: authorName,
          note: row['note']?.toString() ?? '',
          createdAt: _parseDate(row['created_at']),
        );
      }).toList();
    }

    if (results[11]) {
      broadcasts = _rawBroadcasts.map((row) {
        final senderId = row['sent_by']?.toString() ?? '';
        final senderName = nameById[senderId] ?? phoneById[senderId] ?? 'Admin';
        return AdminBroadcast(
          id: row['id'].toString(),
          title: row['title']?.toString() ?? '',
          body: row['body']?.toString() ?? '',
          audience: row['audience']?.toString() ?? 'all_workers',
          zoneId: row['zone_id']?.toString(),
          sentBy: senderId,
          senderName: senderName,
          createdAt: _parseDate(row['created_at']),
        );
      }).toList();
    }

    _recordLiveActivityTransitions(
      prevWorkersById: prevWorkersById,
      prevJobsById: prevJobsById,
      prevPassesById: prevPassesById,
      prevTicketsById: prevTicketsById,
    );

    _lastQuerySuccess = results.every((ok) => ok);
    _lastSyncAt = DateTime.now();
    _loading = false;
    notifyListeners();
  }

  Future<void> _loadDutyCache() async {
    if (_cacheLoaded) return;
    _cacheLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final onlineRaw = prefs.getString('admin_worker_online_cache_v1');
      if (onlineRaw != null && onlineRaw.isNotEmpty) {
        final decoded = jsonDecode(onlineRaw) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          _persistedWorkerOnline[entry.key] = entry.value == true;
        }
      }
      final eventsRaw = prefs.getString('admin_live_activity_v1');
      if (eventsRaw != null && eventsRaw.isNotEmpty) {
        final list = jsonDecode(eventsRaw) as List<dynamic>;
        liveActivity = list
            .whereType<Map<String, dynamic>>()
            .map(
              (m) => AdminAuditItem(
                id: (m['id'] ?? '').toString(),
                actorName: (m['actorName'] ?? 'System').toString(),
                action: (m['action'] ?? 'worker_online').toString(),
                targetType: (m['targetType'] ?? 'ustad-pro').toString(),
                targetId: (m['targetId'] ?? '').toString(),
                reason: (m['reason'] ?? '').toString(),
                detail: (m['detail'] ?? '').toString(),
                createdAt: DateTime.tryParse((m['createdAt'] ?? '').toString()) ??
                    DateTime.now(),
              ),
            )
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _saveDutyCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'admin_worker_online_cache_v1',
        jsonEncode(_persistedWorkerOnline),
      );
      final serialized = liveActivity
          .take(40)
          .map((e) => {
                'id': e.id,
                'actorName': e.actorName,
                'action': e.action,
                'targetType': e.targetType,
                'targetId': e.targetId,
                'reason': e.reason,
                'detail': e.detail,
                'createdAt': e.createdAt.toIso8601String(),
              })
          .toList();
      await prefs.setString('admin_live_activity_v1', jsonEncode(serialized));
    } catch (_) {}
  }

  void _recordLiveActivityTransitions({
    required Map<String, AdminWorker> prevWorkersById,
    required Map<String, AdminJob> prevJobsById,
    required Map<String, AdminPassTx> prevPassesById,
    required Map<String, AdminSupportTicket> prevTicketsById,
  }) {
    final now = DateTime.now();
    final events = <AdminAuditItem>[];

    if (prevWorkersById.isEmpty) {
      // Compare first snapshot after reload against persisted worker duty states
      for (final w in workers) {
        if (_persistedWorkerOnline.containsKey(w.id) &&
            _persistedWorkerOnline[w.id] != w.isOnline) {
          events.add(AdminAuditItem(
            id: 'duty-${w.id}-${now.millisecondsSinceEpoch}',
            actorName: w.fullName,
            action: w.isOnline ? 'worker_went_online' : 'worker_went_offline',
            targetType: 'ustad-pro',
            targetId: w.neighborhoodId,
            reason: w.isOnline
                ? 'Switched ON in UstadPlace Pro'
                : 'Switched OFF in UstadPlace Pro',
            detail: '${AdminConfig.tradeLabel(w.trade)} • ${w.phone}',
            createdAt: w.updatedAt ?? now,
          ));
        }
        _persistedWorkerOnline[w.id] = w.isOnline;
      }

      if (liveActivity.isEmpty && events.isEmpty) {
        final sortedWorkers = [...workers]..sort((a, b) =>
            (b.updatedAt ?? DateTime(2020)).compareTo(a.updatedAt ?? DateTime(2020)));
        for (final w in sortedWorkers.take(8)) {
          events.add(AdminAuditItem(
            id: 'duty-init-${w.id}',
            actorName: w.fullName,
            action: w.isOnline ? 'worker_online' : 'worker_offline',
            targetType: 'ustad-pro',
            targetId: w.neighborhoodId,
            reason: w.isOnline ? 'Active on duty radar' : 'Duty off / paused',
            detail: '${AdminConfig.tradeLabel(w.trade)} • ${w.phone}',
            createdAt: w.updatedAt ?? now,
          ));
        }
      }
      if (events.isNotEmpty) {
        liveActivity = [...events, ...liveActivity].take(40).toList();
      }
      _saveDutyCache();
      return;
    }

    for (final w in workers) {
      final prev = prevWorkersById[w.id];
      _persistedWorkerOnline[w.id] = w.isOnline;
      if (prev == null) continue;
      if (prev.isOnline != w.isOnline) {
        events.add(AdminAuditItem(
          id: 'duty-${w.id}-${now.millisecondsSinceEpoch}',
          actorName: w.fullName,
          action: w.isOnline ? 'worker_went_online' : 'worker_went_offline',
          targetType: 'ustad-pro',
          targetId: w.neighborhoodId,
          reason: w.isOnline
              ? 'Switched ON in UstadPlace Pro'
              : 'Switched OFF in UstadPlace Pro',
          detail: '${AdminConfig.tradeLabel(w.trade)} • ${w.phone}',
          createdAt: w.updatedAt ?? now,
        ));
        latestDutyBanner = w.isOnline
            ? '${w.fullName} went ONLINE (${w.neighborhoodId})'
            : '${w.fullName} went OFFLINE (${w.neighborhoodId})';
      }
    }

    for (final j in jobs) {
      final prev = prevJobsById[j.id];
      if (prev == null) {
        events.add(AdminAuditItem(
          id: 'job-new-${j.id}-${now.millisecondsSinceEpoch}',
          actorName: j.customerName,
          action: 'new_job_posted',
          targetType: 'customer-app',
          targetId: j.neighborhoodId,
          reason: j.titleEn,
          detail: '${AdminConfig.tradeLabel(j.trade)} • ${formatPkr(j.effectivePricePkr)}',
          createdAt: j.createdAt,
        ));
      } else if (prev.status != j.status) {
        events.add(AdminAuditItem(
          id: 'job-st-${j.id}-${now.millisecondsSinceEpoch}',
          actorName: j.customerName,
          action: 'job_${j.status}',
          targetType: 'job_request',
          targetId: j.id,
          reason: '${prev.status} → ${j.status}',
          detail: j.titleEn,
          createdAt: now,
        ));
      }
    }

    for (final p in passTransactions) {
      if (!prevPassesById.containsKey(p.id)) {
        events.add(AdminAuditItem(
          id: 'pass-new-${p.id}',
          actorName: p.workerName,
          action: 'pass_submitted',
          targetType: 'ustad-pro',
          targetId: p.referenceCode,
          reason: '${formatPkr(p.amountPkr)} (${p.provider})',
          detail: 'Pass request ${p.status}',
          createdAt: p.createdAt,
        ));
      }
    }

    for (final t in supportTickets) {
      if (!prevTicketsById.containsKey(t.id)) {
        events.add(AdminAuditItem(
          id: 'sos-new-${t.id}',
          actorName: t.reporterName,
          action: 'ticket_created',
          targetType: t.reporterRole,
          targetId: t.category,
          reason: t.subject,
          detail: 'Priority: ${t.priority}',
          createdAt: t.createdAt,
        ));
      }
    }

    if (events.isNotEmpty) {
      liveActivity = [...events, ...liveActivity].take(40).toList();
      _saveDutyCache();
    }
  }

  List<Map<String, dynamic>> _rawBids = [];
  List<Map<String, dynamic>> _rawPassTxs = [];
  List<Map<String, dynamic>> _rawTickets = [];
  List<Map<String, dynamic>> _rawAuditLogs = [];
  List<Map<String, dynamic>> _rawNotes = [];
  List<Map<String, dynamic>> _rawBroadcasts = [];

  Future<bool> _loadProfiles(
    SupabaseClient client,
    Map<String, Map<String, dynamic>> profileMap,
  ) async {
    try {
      final rows = await client
          .from('profiles')
          .select('*')
          .order('created_at', ascending: false);
      final list = rows.cast<Map<String, dynamic>>();
      for (final row in list) {
        profileMap[row['id'].toString()] = row;
      }
      userAccounts = list.map(_mapUserAccount).toList();
      return true;
    } catch (e) {
      _sectionErrors['profiles'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadWorkersRaw(
    SupabaseClient client,
    List<Map<String, dynamic>> outRows,
  ) async {
    try {
      // worker_profiles has updated_at, NOT created_at — order by updated_at.
      final rows = await client
          .from('worker_profiles')
          .select('*')
          .order('updated_at', ascending: false);
      outRows.addAll(rows.cast<Map<String, dynamic>>());
      return true;
    } catch (e) {
      _sectionErrors['worker_profiles'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadJobs(SupabaseClient client) async {
    try {
      final rows = await client
          .from('job_requests')
          .select('*')
          .order('created_at', ascending: false);
      jobs = rows.cast<Map<String, dynamic>>().map(_mapJob).toList();
      return true;
    } catch (e) {
      _sectionErrors['job_requests'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadBidsRaw(SupabaseClient client) async {
    try {
      final rows = await client
          .from('job_bids')
          .select('*')
          .order('created_at', ascending: false);
      _rawBids = rows.cast<Map<String, dynamic>>();
      return true;
    } catch (e) {
      _sectionErrors['job_bids'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadPassTxRaw(SupabaseClient client) async {
    try {
      final rows = await client
          .from('pass_transactions')
          .select('*')
          .order('created_at', ascending: false);
      _rawPassTxs = rows.cast<Map<String, dynamic>>();
      return true;
    } catch (e) {
      _sectionErrors['pass_transactions'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadSupportTicketsRaw(SupabaseClient client) async {
    try {
      final rows = await client
          .from('support_tickets')
          .select('*')
          .order('created_at', ascending: false);
      _rawTickets = rows.cast<Map<String, dynamic>>();
      return true;
    } catch (e) {
      _sectionErrors['support_tickets'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadReviews(SupabaseClient client) async {
    try {
      final rows = await client
          .from('reviews')
          .select('*')
          .order('created_at', ascending: false);
      reviews = rows.cast<Map<String, dynamic>>().map(_mapReview).toList();
      return true;
    } catch (e) {
      _sectionErrors['reviews'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadZones(SupabaseClient client) async {
    try {
      final rows = await client
          .from('neighborhood_zones')
          .select('*')
          .order('name_en', ascending: true);
      zones = rows.cast<Map<String, dynamic>>().map(_mapZone).toList();
      return true;
    } catch (e) {
      _sectionErrors['neighborhood_zones'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadSettings(SupabaseClient client) async {
    try {
      final row = await client
          .from('platform_settings')
          .select('*')
          .eq('id', 'default')
          .maybeSingle();
      if (row != null) {
        platformSettings = _mapSettings(row);
      }
      return true;
    } catch (e) {
      _sectionErrors['platform_settings'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadAuditLogsRaw(SupabaseClient client) async {
    try {
      final rows = await client
          .from('admin_audit_logs')
          .select('*')
          .order('created_at', ascending: false)
          .limit(60);
      _rawAuditLogs = rows.cast<Map<String, dynamic>>();
      return true;
    } catch (e) {
      _sectionErrors['admin_audit_logs'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadAdminNotesRaw(SupabaseClient client) async {
    try {
      final rows = await client
          .from('admin_notes')
          .select('*')
          .order('created_at', ascending: false)
          .limit(100);
      _rawNotes = rows.cast<Map<String, dynamic>>();
      return true;
    } catch (e) {
      _sectionErrors['admin_notes'] = e.toString();
      return false;
    }
  }

  Future<bool> _loadBroadcastsRaw(SupabaseClient client) async {
    try {
      final rows = await client
          .from('broadcasts')
          .select('*')
          .order('created_at', ascending: false)
          .limit(30);
      _rawBroadcasts = rows.cast<Map<String, dynamic>>();
      return true;
    } catch (e) {
      _sectionErrors['broadcasts'] = e.toString();
      return false;
    }
  }

  void subscribeRealtime() {
    if (_demoMode || _client == null) return;
    _pollTimer ??= Timer.periodic(
      const Duration(seconds: 4),
      (_) => refreshSnapshot(silent: true),
    );
    if (_channel != null) return;
    final client = _client!;
    void triggerSync(PostgresChangePayload _) {
      _debounce?.cancel();
      _debounce = Timer(
        const Duration(milliseconds: 250),
        () => refreshSnapshot(silent: true),
      );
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
          table: 'profiles',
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
          table: 'job_bids',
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
          table: 'reviews',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'neighborhood_zones',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'platform_settings',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'admin_audit_logs',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'admin_notes',
          callback: triggerSync,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'broadcasts',
          callback: triggerSync,
        )
        .subscribe();
  }

  void _unsubscribeRealtime() {
    _debounce?.cancel();
    _pollTimer?.cancel();
    _pollTimer = null;
    if (_channel != null && _client != null) {
      _client!.removeChannel(_channel!);
    }
    _channel = null;
  }

  Future<void> logCnicReveal(String workerId) async {
    if (_demoMode) {
      _prependDemoAudit('cnic_revealed', 'worker_profile', workerId, 'Viewed unmasked CNIC');
      notifyListeners();
      return;
    }
    try {
      await _client?.rpc('admin_log_cnic_reveal', params: {
        'p_worker_id': workerId,
        'p_reason': 'Admin revealed CNIC in console',
      });
      await refreshSnapshot(silent: true);
    } catch (_) {}
  }

  Future<void> logKycMediaView(String workerId, List<String> docSlots) async {
    if (_demoMode) {
      _prependDemoAudit('kyc_media_viewed', 'worker_profile', workerId, docSlots.join(', '));
      notifyListeners();
      return;
    }
    try {
      await _client?.rpc('admin_log_kyc_media_view', params: {
        'p_worker_id': workerId,
        'p_doc_slots': docSlots,
      });
      await refreshSnapshot(silent: true);
    } catch (_) {}
  }

  Future<AdminActionResult> registerTechnician({
    required String fullName,
    required String phone,
    required String trade,
    required List<String> operatingBlocks,
    String? cnicNumber,
    String? notes,
  }) async {
    final cleanName = fullName.trim();
    final cleanPhone = phone.trim();
    if (cleanName.length < 2) {
      return const AdminActionResult(
        ok: false,
        error: 'Enter technician full name (min 2 characters).',
      );
    }
    if (cleanPhone.length < 10) {
      return const AdminActionResult(
        ok: false,
        error: 'Enter a valid Pakistani phone number.',
      );
    }

    if (_demoMode) {
      final newId = 'w-demo-${DateTime.now().millisecondsSinceEpoch}';
      final zoneId =
          operatingBlocks.isNotEmpty ? operatingBlocks.first : 'johar-7';
      workers = [
        AdminWorker(
          id: newId,
          fullName: cleanName,
          phone: cleanPhone,
          trade: trade,
          experienceYears: 1,
          cnicNumber: (cnicNumber != null && cnicNumber.trim().isNotEmpty)
              ? cnicNumber.trim()
              : '42101-0000000-0',
          kycStatus: 'verified',
          isOnline: false,
          isBusy: false,
          isSuspended: false,
          rating: 5.0,
          reviewCount: 0,
          completedJobs: 0,
          startingRatePkr: 700,
          neighborhoodId: zoneId,
          lat: AdminConfig.defaultCenterLat,
          lng: AdminConfig.defaultCenterLng,
          passExpiresAt: DateTime.now().add(const Duration(days: 30)),
          updatedAt: DateTime.now(),
          bioEn: (notes != null && notes.trim().isNotEmpty)
              ? notes.trim()
              : 'Manually onboarded & verified in person by Admin.',
        ),
        ...workers,
      ];
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: 'Registered $cleanName (Demo Sandbox, verified & offline).',
      );
    }

    final token = _client?.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) {
      return const AdminActionResult(
        ok: false,
        error: 'Admin session token missing. Please sign in again.',
      );
    }

    try {
      final baseUrl = AdminConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '');
      final response = await http
          .post(
            Uri.parse('$baseUrl/api/admin/technicians'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'fullName': cleanName,
              'phone': cleanPhone,
              'trade': trade,
              'operatingBlocks': operatingBlocks,
              if (cnicNumber != null && cnicNumber.trim().isNotEmpty)
                'cnicNumber': cnicNumber.trim(),
              if (notes != null && notes.trim().isNotEmpty)
                'notes': notes.trim(),
            }),
          )
          .timeout(const Duration(seconds: 20));

      final body = jsonDecode(response.body.isNotEmpty ? response.body : '{}');
      if (response.statusCode >= 200 && response.statusCode < 300) {
        await refreshSnapshot();
        return AdminActionResult(
          ok: true,
          message:
              'Technician "$cleanName" registered & verified (starts offline).',
        );
      }

      final errMsg = (body is Map && body['error'] != null)
          ? body['error'].toString()
          : 'Registration failed (${response.statusCode}).';
      return AdminActionResult(ok: false, error: errMsg);
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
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
        final grantTrial = approve && w.kycStatus != 'verified' && w.isPassExpired;
        return w.copyWith(
          kycStatus: status,
          kycRejectionReason: approve ? null : (reason ?? 'Incomplete CNIC photo'),
          passExpiresAt: grantTrial
              ? DateTime.now().add(Duration(days: platformSettings.trialPassDays))
              : w.passExpiresAt,
        );
      }).toList();
      _prependDemoAudit(approve ? 'kyc_verified' : 'kyc_rejected', 'worker_profile', workerId, reason ?? status);
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: approve ? 'KYC verified.' : 'KYC rejected.',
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
      _prependDemoAudit(
        suspended ? 'worker_suspended' : 'worker_reinstated',
        'worker_profile',
        workerId,
        reason ?? '',
      );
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

  Future<AdminActionResult> extendWorkerPass({
    required String workerId,
    required int days,
    required String reason,
  }) async {
    if (_demoMode) {
      workers = workers.map((w) {
        if (w.id != workerId) return w;
        final base = w.passExpiresAt != null && w.passExpiresAt!.isAfter(DateTime.now())
            ? w.passExpiresAt!
            : DateTime.now();
        return w.copyWith(passExpiresAt: base.add(Duration(days: days)));
      }).toList();
      _prependDemoAudit('pass_extended', 'worker_profile', workerId, '+$days days • $reason');
      notifyListeners();
      return AdminActionResult(ok: true, message: 'Extended pass by +$days days.');
    }
    try {
      await _client!.rpc('admin_extend_worker_pass', params: {
        'p_worker_id': workerId,
        'p_days': days,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return AdminActionResult(ok: true, message: 'Extended pass by +$days days.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> setWorkerOnline({
    required String workerId,
    required bool isOnline,
    String reason = 'Admin duty override',
  }) async {
    if (_demoMode) {
      workers = workers
          .map((w) => w.id == workerId ? w.copyWith(isOnline: isOnline) : w)
          .toList();
      _prependDemoAudit(
        isOnline ? 'worker_set_online' : 'worker_forced_offline',
        'worker_profile',
        workerId,
        reason,
      );
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: isOnline ? 'Technician set online.' : 'Technician forced offline.',
      );
    }
    try {
      await _client!.rpc('admin_set_worker_online', params: {
        'p_worker_id': workerId,
        'p_is_online': isOnline,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return AdminActionResult(
        ok: true,
        message: isOnline ? 'Technician set online.' : 'Technician forced offline.',
      );
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> editWorkerTradeRate({
    required String workerId,
    required String trade,
    required int startingRatePkr,
    required String reason,
  }) async {
    if (_demoMode) {
      workers = workers
          .map((w) => w.id == workerId
              ? w.copyWith(trade: trade, startingRatePkr: startingRatePkr)
              : w)
          .toList();
      _prependDemoAudit(
        'worker_trade_rate_updated',
        'worker_profile',
        workerId,
        '$trade • ${formatPkr(startingRatePkr)} ($reason)',
      );
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Trade & rate updated.');
    }
    try {
      await _client!.rpc('admin_edit_worker_trade_rate', params: {
        'p_worker_id': workerId,
        'p_trade': trade,
        'p_starting_rate_pkr': startingRatePkr,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Trade & rate updated.');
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
      _prependDemoAudit('worker_updated_by_admin', 'worker_profile', workerId, '$fullName • $trade');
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

  Future<AdminActionResult> setCustomerBlock({
    required String customerId,
    required bool blocked,
    String? reason,
  }) async {
    if (_demoMode) {
      userAccounts = userAccounts
          .map((u) => u.id == customerId
              ? u.copyWith(
                  isBlocked: blocked,
                  blockedReason: blocked ? reason : null,
                  blockedAt: blocked ? DateTime.now() : null,
                )
              : u)
          .toList();
      _prependDemoAudit(
        blocked ? 'customer_blocked' : 'customer_unblocked',
        'profile',
        customerId,
        reason ?? '',
      );
      notifyListeners();
      return AdminActionResult(
        ok: true,
        message: blocked ? 'Customer blocked.' : 'Customer unblocked.',
      );
    }
    try {
      final adminId = _client!.auth.currentUser?.id;
      final rows = await _client!
          .from('profiles')
          .update({
            'is_blocked': blocked,
            'blocked_reason': blocked ? reason : null,
            'blocked_at': blocked ? DateTime.now().toIso8601String() : null,
            'blocked_by': blocked ? adminId : null,
          })
          .eq('id', customerId)
          .select('id');
      if (rows.isEmpty) {
        return const AdminActionResult(
          ok: false,
          error: 'Update was blocked by permissions or customer was not found.',
        );
      }
      try {
        await _client!.rpc('admin_add_note', params: {
          'p_entity_type': 'customer',
          'p_entity_id': customerId,
          'p_note': blocked
              ? 'Customer BLOCKED${reason != null && reason.isNotEmpty ? ': $reason' : ''}'
              : 'Customer UNBLOCKED${reason != null && reason.isNotEmpty ? ': $reason' : ''}',
        });
      } catch (_) {}
      await refreshSnapshot();
      return AdminActionResult(
        ok: true,
        message: blocked ? 'Customer blocked.' : 'Customer unblocked.',
      );
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> addAdminNote({
    required String entityType,
    required String entityId,
    required String note,
  }) async {
    if (_demoMode) {
      adminNotes = [
        AdminNote(
          id: 'note-${DateTime.now().millisecondsSinceEpoch}',
          entityType: entityType,
          entityId: entityId,
          authorId: 'demo-admin',
          authorName: 'Danish Admin',
          note: note,
          createdAt: DateTime.now(),
        ),
        ...adminNotes,
      ];
      _prependDemoAudit('admin_note', entityType, entityId, note);
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Admin note saved.');
    }
    try {
      await _client!.rpc('admin_add_note', params: {
        'p_entity_type': entityType,
        'p_entity_id': entityId,
        'p_note': note,
      });
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Admin note saved.');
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
        tx = t.copyWith(status: approve ? 'verified' : 'rejected', note: note);
        return tx!;
      }).toList();
      if (approve && tx != null) {
        await extendWorkerPass(
          workerId: tx!.workerId,
          days: tx!.planDays,
          reason: note ?? 'Pass tx verified',
        );
      }
      _prependDemoAudit(
        approve ? 'pass_tx_verified' : 'pass_tx_rejected',
        'pass_transaction',
        txId,
        note ?? '',
      );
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
        if (action == 'cancel') {
          return j.copyWith(status: 'cancelled', cancelledReason: reason);
        }
        if (action == 'force_complete') {
          return j.copyWith(status: 'completed', finalPricePkr: j.offerPricePkr);
        }
        if (action == 'reassign') {
          return j.copyWith(status: 'arriving', assignedWorkerId: workerId);
        }
        return j;
      }).toList();
      _prependDemoAudit('job_$action', 'job_request', jobId, reason ?? workerId ?? '');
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
          .map((t) => t.id == ticketId
              ? t.copyWith(status: status, resolutionNote: adminNote)
              : t)
          .toList();
      _prependDemoAudit('ticket_update', 'support_ticket', ticketId, '$status • $adminNote');
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Support ticket updated.');
    }
    try {
      final adminId = _client!.auth.currentUser?.id;
      final rows = await _client!
          .from('support_tickets')
          .update({
            'status': status,
            'resolution_note': adminNote,
            'resolved_by': status == 'resolved' ? adminId : null,
            'resolved_at':
                status == 'resolved' ? DateTime.now().toIso8601String() : null,
          })
          .eq('id', ticketId)
          .select('id');
      if (rows.isEmpty) {
        return const AdminActionResult(
          ok: false,
          error: 'Update was blocked by permissions or ticket was not found.',
        );
      }
      try {
        await _client!.rpc('admin_add_note', params: {
          'p_entity_type': 'ticket',
          'p_entity_id': ticketId,
          'p_note': 'Ticket marked $status: $adminNote',
        });
      } catch (_) {}
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Support ticket updated.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> moderateReview({
    required String reviewId,
    required String status,
    String? reason,
  }) async {
    if (_demoMode) {
      reviews = reviews
          .map((r) => r.id == reviewId
              ? r.copyWith(moderationStatus: status, moderationReason: reason)
              : r)
          .toList();
      _prependDemoAudit('review_$status', 'review', reviewId, reason ?? status);
      notifyListeners();
      return AdminActionResult(ok: true, message: 'Review marked $status.');
    }
    try {
      final adminId = _client!.auth.currentUser?.id;
      final rows = await _client!
          .from('reviews')
          .update({
            'moderation_status': status,
            'moderation_reason': reason,
            'moderated_by': adminId,
            'moderated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', reviewId)
          .select('id');
      if (rows.isEmpty) {
        return const AdminActionResult(
          ok: false,
          error: 'Update was blocked by permissions or review was not found.',
        );
      }
      try {
        await _client!.rpc('admin_add_note', params: {
          'p_entity_type': 'review',
          'p_entity_id': reviewId,
          'p_note': 'Review $status${reason != null && reason.isNotEmpty ? ': $reason' : ''}',
        });
      } catch (_) {}
      await refreshSnapshot();
      return AdminActionResult(ok: true, message: 'Review marked $status.');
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
      _prependDemoAudit('review_deleted', 'review', reviewId, reason);
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Review deleted.');
    }
    try {
      await _client!.rpc('admin_delete_review', params: {
        'p_review_id': reviewId,
        'p_reason': reason,
      });
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Review deleted.');
    } catch (e) {
      return AdminActionResult(ok: false, error: e.toString());
    }
  }

  Future<AdminActionResult> sendBroadcast({
    required String title,
    required String body,
    required String audience,
    String? zoneId,
  }) async {
    if (_demoMode) {
      broadcasts = [
        AdminBroadcast(
          id: 'bc-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          body: body,
          audience: audience,
          zoneId: audience == 'zone' ? zoneId : null,
          sentBy: 'demo-admin',
          senderName: 'Danish Admin',
          createdAt: DateTime.now(),
        ),
        ...broadcasts,
      ];
      _prependDemoAudit('broadcast_sent', 'broadcast', audience, title);
      notifyListeners();
      return const AdminActionResult(ok: true, message: 'Broadcast published.');
    }
    try {
      final adminId = _client!.auth.currentUser?.id;
      final rows = await _client!
          .from('broadcasts')
          .insert({
            'title': title.trim(),
            'body': body.trim(),
            'audience': audience,
            'zone_id': audience == 'zone' ? zoneId : null,
            'sent_by': adminId,
          })
          .select('id');
      if (rows.isEmpty) {
        return const AdminActionResult(
          ok: false,
          error: 'Broadcast insert was blocked by permissions.',
        );
      }
      try {
        await _client!.rpc('admin_add_note', params: {
          'p_entity_type': 'broadcast',
          'p_entity_id': '${rows.first['id']}',
          'p_note': 'Broadcast ($audience): ${title.trim()}',
        });
      } catch (_) {}
      await refreshSnapshot();
      return const AdminActionResult(ok: true, message: 'Broadcast published.');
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
      _prependDemoAudit(
        'zone_upserted',
        'neighborhood_zone',
        zone.id,
        '${zone.nameEn} • ${zone.surgeMultiplier}x',
      );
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
        'platform_settings_updated',
        'platform_settings',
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

  void _prependDemoAudit(
    String action,
    String targetType,
    String targetId,
    String detail,
  ) {
    auditLogs = [
      AdminAuditItem(
        id: 'audit-${DateTime.now().millisecondsSinceEpoch}',
        actorName: 'Danish Admin',
        action: action,
        targetType: targetType,
        targetId: targetId,
        reason: detail,
        detail: detail,
        createdAt: DateTime.now(),
      ),
      ...auditLogs,
    ];
  }

  AdminWorker _mapWorker(
    Map<String, dynamic> r,
    String? profileName,
    String? profilePhone,
  ) {
    final urName = r['full_name_ur']?.toString().trim() ?? '';
    final phone = profilePhone ?? r['phone']?.toString() ?? '';
    final resolvedName = (profileName != null && profileName.isNotEmpty)
        ? profileName
        : (urName.isNotEmpty
            ? urName
            : (phone.isNotEmpty ? phone : r['id'].toString()));
    return AdminWorker(
      id: r['id'].toString(),
      fullName: resolvedName,
      fullNameUr: urName,
      phone: phone,
      trade: r['trade']?.toString() ?? 'electrician',
      experienceYears: (r['experience_years'] as num?)?.toInt() ?? 1,
      cnicNumber: r['cnic_number']?.toString() ?? '',
      kycStatus: r['kyc_status']?.toString() ?? 'pending',
      kycFrontUrl: r['cnic_front_url']?.toString(),
      kycBackUrl: r['cnic_back_url']?.toString(),
      kycSelfieUrl: r['selfie_url']?.toString(),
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
      updatedAt: r['updated_at'] != null
          ? DateTime.tryParse(r['updated_at'].toString())
          : null,
      bioEn: r['bio_en']?.toString() ?? '',
    );
  }

  AdminJob _mapJob(Map<String, dynamic> r) => AdminJob(
        id: r['id'].toString(),
        customerId: r['customer_id']?.toString() ?? '',
        customerName: r['customer_name']?.toString() ?? 'Customer',
        customerPhone: r['customer_phone']?.toString() ?? '',
        trade: r['trade']?.toString() ?? 'electrician',
        titleEn: r['title_en']?.toString() ?? 'Repair Request',
        description: r['description']?.toString() ?? '',
        urgency: r['urgency']?.toString() ?? 'same_day',
        neighborhoodId: r['neighborhood_id']?.toString() ?? 'johar-7',
        addressNote: r['address_note']?.toString() ?? '',
        offerPricePkr: (r['offer_price_pkr'] as num?)?.toInt() ?? 0,
        status: r['status']?.toString() ?? 'open',
        assignedWorkerId: r['assigned_worker_id']?.toString(),
        acceptedBidId: r['accepted_bid_id']?.toString(),
        startPin: r['start_pin']?.toString(),
        cancelledReason: r['cancelled_reason']?.toString(),
        zeroOnlineFlagged: r['zero_online_flagged'] == true,
        lat: (r['lat'] as num?)?.toDouble(),
        lng: (r['lng'] as num?)?.toDouble(),
        createdAt: _parseDate(r['created_at']),
        completedAt: r['completed_at'] != null
            ? DateTime.tryParse(r['completed_at'].toString())
            : null,
      );

  AdminUserAccount _mapUserAccount(Map<String, dynamic> r) {
    final name = r['full_name']?.toString().trim() ?? '';
    final phone = r['phone']?.toString() ?? '';
    return AdminUserAccount(
      id: r['id'].toString(),
      fullName: name.isNotEmpty ? name : (phone.isNotEmpty ? phone : r['id'].toString()),
      phone: phone,
      role: r['role']?.toString() ?? 'customer',
      preferredLanguage: r['preferred_language']?.toString() ?? 'en',
      isBlocked: (r['is_blocked'] as bool?) ?? false,
      blockedReason: r['blocked_reason']?.toString(),
      blockedAt: r['blocked_at'] != null
          ? DateTime.tryParse(r['blocked_at'].toString())
          : null,
      createdAt: _parseDate(r['created_at']),
    );
  }

  AdminSupportTicket _mapTicket(Map<String, dynamic> r, String reporterName) =>
      AdminSupportTicket(
        id: r['id'].toString(),
        reporterId: r['reporter_id']?.toString() ?? '',
        reporterName: reporterName,
        reporterRole: r['reporter_role']?.toString() ?? 'customer',
        priority: r['priority']?.toString() ?? 'normal',
        category: r['category']?.toString() ?? 'other',
        subject: r['subject']?.toString() ?? 'Support Ticket',
        description: r['description']?.toString() ?? '',
        status: r['status']?.toString() ?? 'open',
        resolutionNote: r['resolution_note']?.toString(),
        createdAt: _parseDate(r['created_at']),
        resolvedAt: r['resolved_at'] != null
            ? DateTime.tryParse(r['resolved_at'].toString())
            : null,
      );

  AdminReview _mapReview(Map<String, dynamic> r) => AdminReview(
        id: r['id'].toString(),
        jobId: r['job_id']?.toString() ?? '',
        workerId: r['worker_id']?.toString() ?? '',
        customerId: r['customer_id']?.toString() ?? '',
        customerName: r['customer_name']?.toString() ?? 'Customer',
        rating: (r['rating'] as num?)?.toInt() ?? 5,
        comment: r['comment']?.toString() ?? '',
        moderationStatus: r['moderation_status']?.toString() ?? 'approved',
        moderationReason: r['moderation_reason']?.toString(),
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

  AdminPlatformSettings _mapSettings(Map<String, dynamic> r) =>
      AdminPlatformSettings(
        autoDispatchEnabled: (r['auto_dispatch_enabled'] as bool?) ?? true,
        dispatchTurnSeconds: (r['dispatch_turn_seconds'] as num?)?.toInt() ?? 10,
        requireKycForBidding: (r['require_kyc_for_bidding'] as bool?) ?? true,
        requirePassForBidding:
            (r['require_pass_for_bidding'] as bool?) ?? true,
        maintenanceMode: (r['maintenance_mode'] as bool?) ?? false,
        weeklyPassPricePkr:
            (r['weekly_pass_price_pkr'] as num?)?.toInt() ?? 250,
        monthlyPassPricePkr:
            (r['monthly_pass_price_pkr'] as num?)?.toInt() ?? 800,
        trialPassDays: (r['trial_pass_days'] as num?)?.toInt() ?? 30,
        pilotBannerText: r['pilot_banner_text']?.toString() ?? '',
        nayapayNumber: r['nayapay_number']?.toString() ?? '',
        supportWhatsapp: r['support_whatsapp']?.toString() ?? '',
      );

  AdminAuditItem _mapAudit(Map<String, dynamic> r, String actorName) {
    final reason = r['reason']?.toString().trim() ?? '';
    final targetType = r['target_type']?.toString() ?? '';
    final targetId = r['target_id']?.toString() ?? '';
    final details = r['details'];
    final oldVal = r['old_value'];
    final newVal = r['new_value'];

    final parts = <String>[];
    if (reason.isNotEmpty) {
      parts.add(reason);
    } else if (details is Map && details.isNotEmpty) {
      parts.add(details.entries.map((e) => '${e.key}: ${e.value}').join(', '));
    }
    if (oldVal is Map && newVal is Map && oldVal.isNotEmpty && newVal.isNotEmpty) {
      parts.add('${oldVal.toString()} -> ${newVal.toString()}');
    }

    return AdminAuditItem(
      id: r['id'].toString(),
      actorName: actorName,
      action: r['action']?.toString() ?? '',
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      detail: parts.join(' • '),
      createdAt: _parseDate(r['created_at']),
    );
  }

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
        rating: 4.9,
        reviewCount: 38,
        completedJobs: 42,
        startingRatePkr: 700,
        neighborhoodId: 'johar-7',
        lat: 24.9225,
        lng: 67.1294,
        passExpiresAt: DateTime.now().add(const Duration(days: 22)),
        updatedAt: DateTime.now(),
        bioEn: 'UPS, main breaker panel & split AC wiring specialist.',
      ),
      AdminWorker(
        id: 'w-demo-2',
        fullName: 'Kamran Plumber',
        phone: '+92 300 4419820',
        trade: 'plumber',
        experienceYears: 4,
        cnicNumber: '42201-5920144-3',
        kycStatus: 'pending',
        isOnline: false,
        isSuspended: false,
        rating: 4.8,
        reviewCount: 12,
        completedJobs: 14,
        startingRatePkr: 800,
        neighborhoodId: 'johar-13',
        lat: 24.9148,
        lng: 67.1245,
        passExpiresAt: DateTime.now().subtract(const Duration(days: 1)),
        updatedAt: DateTime.now().subtract(const Duration(hours: 2)),
        bioEn: 'Motor pump, concealed geyser pipework & tank float repairs.',
      ),
    ];
    jobs = [
      AdminJob(
        id: 'job-demo-101',
        customerId: 'u-demo-1',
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
        lat: 24.9228,
        lng: 67.1302,
        createdAt: DateTime.now().subtract(const Duration(minutes: 16)),
      ),
      AdminJob(
        id: 'job-demo-102',
        customerId: 'u-demo-1',
        customerName: 'Ayesha Siddiqui',
        customerPhone: '+92 321 2948112',
        trade: 'ac_tech',
        titleEn: 'Split AC Gas Top-up & Wash',
        description: '1.5 ton inverter cooling dropped.',
        urgency: 'same_day',
        neighborhoodId: 'johar-10',
        addressNote: 'Apt 3B, Block 10',
        offerPricePkr: 2400,
        finalPricePkr: 2400,
        status: 'arriving',
        assignedWorkerId: 'w-demo-1',
        startPin: '7834',
        lat: 24.9165,
        lng: 67.1235,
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
        preferredLanguage: 'en',
        createdAt: DateTime.now().subtract(const Duration(days: 12)),
      ),
      AdminUserAccount(
        id: 'w-demo-1',
        fullName: 'Ansar Ahmed',
        phone: '+92 336 2377416',
        role: 'worker',
        preferredLanguage: 'ur',
        createdAt: DateTime.now().subtract(const Duration(days: 18)),
      ),
      AdminUserAccount(
        id: 'admin-demo-1',
        fullName: 'Danish Admin',
        phone: '+92 336 2377416',
        role: 'admin',
        preferredLanguage: 'en',
        createdAt: DateTime.now().subtract(const Duration(days: 45)),
      ),
    ];
    passTransactions = [
      AdminPassTx(
        id: 'tx-demo-1',
        workerId: 'w-demo-2',
        workerName: 'Kamran Plumber',
        workerPassExpiresAt: workers[1].passExpiresAt,
        amountPkr: 800,
        planDays: 30,
        provider: 'jazzcash',
        walletPhone: '+92 300 4419820',
        referenceCode: 'TID-88492014',
        status: 'pending',
        createdAt: DateTime.now().subtract(const Duration(minutes: 18)),
      ),
    ];
    supportTickets = [
      AdminSupportTicket(
        id: 'tic-demo-1',
        reporterId: 'u-demo-1',
        reporterName: 'Ayesha Siddiqui',
        reporterRole: 'customer',
        priority: 'critical',
        category: 'sos',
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
        customerId: 'u-demo-1',
        customerName: 'Bilal Raza',
        rating: 5,
        comment: 'Fixed UPS changeover neatly within 25 minutes.',
        moderationStatus: 'approved',
        createdAt: DateTime.now().subtract(const Duration(days: 2)),
      ),
    ];
    adminNotes = const [];
    broadcasts = const [];
    zones = const [
      AdminZone(
        id: 'johar-7',
        nameEn: 'Gulistan-e-Johar Block 7',
        nameUr: 'گلستانِ جوہر بلاک 7',
        zone: 'Gulistan-e-Johar',
        lat: 24.9225,
        lng: 67.1294,
        isActive: true,
        surgeMultiplier: 1.0,
      ),
      AdminZone(
        id: 'johar-13',
        nameEn: 'Gulistan-e-Johar Block 13',
        nameUr: 'گلستانِ جوہر بلاک 13',
        zone: 'Gulistan-e-Johar',
        lat: 24.9148,
        lng: 67.1245,
        isActive: true,
        surgeMultiplier: 1.15,
      ),
    ];
    auditLogs = [
      AdminAuditItem(
        id: 'audit-1',
        actorName: 'Danish Admin',
        action: 'system_boot',
        targetType: 'platform',
        targetId: 'default',
        reason: 'Demo Sandbox ready',
        detail: 'Demo Sandbox ready for Customer & Pro testing',
        createdAt: DateTime.now(),
      ),
    ];
    liveActivity = [
      AdminAuditItem(
        id: 'duty-init-w-demo-1',
        actorName: 'Ansar Ahmed',
        action: 'worker_online',
        targetType: 'ustad-pro',
        targetId: 'johar-7',
        reason: 'Active on duty radar',
        detail: 'Electrician • +92 336 2377416',
        createdAt: DateTime.now(),
      ),
      AdminAuditItem(
        id: 'duty-init-w-demo-2',
        actorName: 'Kamran Plumber',
        action: 'worker_offline',
        targetType: 'ustad-pro',
        targetId: 'johar-13',
        reason: 'Duty off / paused',
        detail: 'Plumber • +92 300 4419820',
        createdAt: DateTime.now().subtract(const Duration(hours: 2)),
      ),
    ];
  }
}
