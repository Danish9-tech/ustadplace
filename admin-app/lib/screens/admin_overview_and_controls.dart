import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';

class AdminOverviewTab extends StatefulWidget {
  final String externalSearch;
  final ValueChanged<int> onJumpToTechnicians;
  final ValueChanged<int> onJumpToCustomers;
  final ValueChanged<int> onJumpToJobs;
  final ValueChanged<int> onJumpToPasses;
  final ValueChanged<int> onJumpToReviewsSos;
  final VoidCallback onJumpToControls;
  final VoidCallback onJumpToLiveDispatch;
  final VoidCallback onJumpToZonesTrades;
  final VoidCallback onJumpToRevenue;
  final VoidCallback onJumpToAuditLog;

  const AdminOverviewTab({
    super.key,
    this.externalSearch = '',
    required this.onJumpToTechnicians,
    required this.onJumpToCustomers,
    required this.onJumpToJobs,
    required this.onJumpToPasses,
    required this.onJumpToReviewsSos,
    required this.onJumpToControls,
    required this.onJumpToLiveDispatch,
    required this.onJumpToZonesTrades,
    required this.onJumpToRevenue,
    required this.onJumpToAuditLog,
  });

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  final _feedSearchCtrl = TextEditingController();
  bool _savingSwitch = false;
  int _feedSegment = 0; // 0=All, 1=Open, 2=Assigned, 3=Arriving, 4=Completed, 5=Cancelled
  String _feedSearch = '';
  int _feedPage = 0;
  String _gmvRange = '30D'; // 7D, 30D, 90D, ALL
  double _mapZoom = 1.0;
  int _mapModeIndex = 0; // 0=Google Map, 1=Google Satellite, 2=Radar
  bool _mapAllZones = false;
  String? _savedFilterSummary;

  static const int _pageSize = 5;

  @override
  void initState() {
    super.initState();
    if (widget.externalSearch.isNotEmpty) {
      _feedSearch = widget.externalSearch;
      _feedSearchCtrl.text = widget.externalSearch;
    }
  }

  @override
  void didUpdateWidget(covariant AdminOverviewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearch != widget.externalSearch) {
      _feedSearch = widget.externalSearch;
      _feedSearchCtrl.text = widget.externalSearch;
      _feedPage = 0;
    }
  }

  @override
  void dispose() {
    _feedSearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleSetting(
    String label,
    AdminPlatformSettings next,
  ) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: 'Confirm Control Change',
      message: 'Apply "$label" across UstadPlace apps?',
      confirmLabel: 'Apply',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _savingSwitch = true);
    final res = await AdminSupabaseService.instance.updatePlatformSettings(next);
    if (!mounted) return;
    setState(() => _savingSwitch = false);
    showAdminFeedback(context, res);
  }

  String _csvEscape(String value) => '"${value.replaceAll('"', '""')}"';

  Future<void> _exportDispatchCsv(List<AdminJob> rows) async {
    final lines = <String>[
      'id,title,customer,phone,zone,trade,value_pkr,status,posted_at',
      for (final j in rows)
        [
          _csvEscape(j.id),
          _csvEscape(j.titleEn),
          _csvEscape(j.customerName),
          _csvEscape(j.customerPhone),
          _csvEscape(j.neighborhoodId),
          _csvEscape(AdminConfig.tradeLabel(j.trade)),
          '${j.effectivePricePkr}',
          _csvEscape(j.status),
          _csvEscape(j.createdAt.toIso8601String()),
        ].join(','),
    ];
    final csv = lines.join('\n');
    await Clipboard.setData(ClipboardData(text: csv));

    final uri = Uri.dataFromString(
      csv,
      mimeType: 'text/csv',
      encoding: utf8,
    );
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}

    if (!mounted) return;
    showAdminFeedback(
      context,
      AdminActionResult(
        ok: true,
        message: 'Exported ${rows.length} dispatch rows (CSV copied).',
      ),
    );
  }

  void _openJobDrawer(AdminJob job) {
    final svc = AdminSupabaseService.instance;
    final matchedWorkers =
        svc.workers.where((w) => w.id == job.assignedWorkerId);
    final assigned = matchedWorkers.isEmpty ? null : matchedWorkers.first;
    final bids = svc.bids.where((b) => b.jobId == job.id).toList();
    final notes = svc.adminNotes
        .where((n) => n.entityType == 'job' && n.entityId == job.id)
        .toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      job.titleEn,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: AdminPalette.ink,
                      ),
                    ),
                  ),
                  _jobStatusPill(job.status),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${AdminConfig.tradeLabel(job.trade)} • ${job.neighborhoodId} • ${formatPkr(job.effectivePricePkr)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AdminPalette.teal,
                ),
              ),
              if (job.description.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  job.description,
                  style: TextStyle(
                    fontSize: 13,
                    color: AdminPalette.mutedInk,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  AdminStatusPill.neutral(
                    'Customer: ${job.customerName} (${job.customerPhone})',
                  ),
                  AdminStatusPill.neutral(
                    'Ustad: ${assigned != null ? assigned.fullName : 'Unassigned'}',
                  ),
                  if (job.startPin?.isNotEmpty ?? false)
                    AdminStatusPill.sky('PIN: ${job.startPin}'),
                  AdminStatusPill.neutral(
                    'Posted: ${formatShortDate(job.createdAt)}',
                  ),
                ],
              ),
              if (bids.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Submitted Bids',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                for (final b in bids)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AdminPalette.obsidian,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminPalette.hairline),
                    ),
                    child: Text(
                      '${b.workerName} • ${formatPkr(b.amountPkr)} • ${b.etaMinutes}m ETA (${b.status})',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AdminPalette.ink,
                      ),
                    ),
                  ),
              ],
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  'Admin Notes (${notes.length})',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 6),
                for (final n in notes.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${n.authorName}: ${n.note}',
                      style: TextStyle(
                        fontSize: 12,
                        color: AdminPalette.mutedInk,
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (job.isActive)
                    ElevatedButton.icon(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final confirm = await showAdminConfirmDialog(
                          context: context,
                          title: 'Force Complete Job',
                          message: 'Mark "${job.titleEn}" as completed?',
                          confirmLabel: 'Mark Completed',
                          showReasonField: true,
                        );
                        if (confirm?.confirmed != true || !mounted) return;
                        final res = await svc.overrideJob(
                          jobId: job.id,
                          action: 'force_complete',
                          reason: confirm!.reason.isEmpty ? null : confirm.reason,
                        );
                        if (mounted) showAdminFeedback(context, res);
                      },
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Force Complete'),
                    ),
                  if (job.status == 'open' || job.isActive)
                    OutlinedButton.icon(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final confirm = await showAdminConfirmDialog(
                          context: context,
                          title: 'Cancel Job',
                          message:
                              'Cancel "${job.titleEn}" and log reason in admin_audit_logs.',
                          confirmLabel: 'Cancel Job',
                          destructive: true,
                          showReasonField: true,
                          requireReason: true,
                        );
                        if (confirm?.confirmed != true || !mounted) return;
                        final res = await svc.overrideJob(
                          jobId: job.id,
                          action: 'cancel',
                          reason: confirm!.reason,
                        );
                        if (mounted) showAdminFeedback(context, res);
                      },
                      icon: const Icon(
                        Icons.cancel_outlined,
                        size: 16,
                        color: AdminPalette.rose,
                      ),
                      label: const Text(
                        'Cancel Job',
                        style: TextStyle(color: AdminPalette.rose),
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      widget.onJumpToJobs(job.status == 'open'
                          ? 0
                          : job.isActive
                              ? 1
                              : job.status == 'completed'
                                  ? 2
                                  : 3);
                    },
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Manage in Jobs Tab'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  AdminStatusPill _jobStatusPill(String status) {
    switch (status) {
      case 'open':
        return AdminStatusPill.orange('Open');
      case 'assigned':
        return AdminStatusPill.sky('Assigned');
      case 'arriving':
        return AdminStatusPill.sky('Arriving');
      case 'completed':
        return AdminStatusPill.emerald('Completed');
      default:
        return AdminStatusPill.rose('Cancelled');
    }
  }

  String _staleTag(DateTime createdAt, DateTime now) {
    final diff = now.difference(createdAt);
    final days = diff.inDays;
    final hours = diff.inHours % 24;
    if (days >= 1) return 'Stale • ${days}d ${hours}h';
    return 'Stale • ${diff.inHours}h';
  }

  List<_DayGmvPoint> _computeGmvSeries(List<AdminJob> jobs, DateTime now) {
    final todayStart = DateTime(now.year, now.month, now.day);
    final completed = jobs.where((j) => j.status == 'completed').toList();

    int daysWindow;
    if (_gmvRange == '7D') {
      daysWindow = 7;
    } else if (_gmvRange == '30D') {
      daysWindow = 30;
    } else if (_gmvRange == '90D') {
      daysWindow = 90;
    } else {
      if (completed.isEmpty) {
        daysWindow = 30;
      } else {
        final earliest = completed
            .map((j) => (j.completedAt ?? j.createdAt).toLocal())
            .reduce((a, b) => a.isBefore(b) ? a : b);
        daysWindow = math.max(7, todayStart.difference(earliest).inDays + 2);
        daysWindow = math.min(daysWindow, 120);
      }
    }

    return List<_DayGmvPoint>.generate(daysWindow, (idx) {
      final day = todayStart.subtract(Duration(days: daysWindow - 1 - idx));
      final nextDay = day.add(const Duration(days: 1));
      final total = completed.where((j) {
        final ts = (j.completedAt ?? j.createdAt).toLocal();
        return !ts.isBefore(day) && ts.isBefore(nextDay);
      }).fold<int>(0, (sum, j) => sum + j.effectivePricePkr);
      final label = daysWindow <= 7
          ? _shortWeekday(day.weekday)
          : '${day.day.toString().padLeft(2, '0')} ${_shortMonth(day.month)}';
      return _DayGmvPoint(label: label, amountPkr: total);
    });
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final hasSynced = svc.lastSyncAt != null || svc.isDemoMode;

    bool tableOk(String key) =>
        hasSynced && !svc.sectionErrors.containsKey(key);

    final workersOk = tableOk('worker_profiles');
    final jobsOk = tableOk('job_requests');
    final bidsOk = tableOk('job_bids');
    final passesOk = tableOk('pass_transactions');
    final ticketsOk = tableOk('support_tickets');
    final settingsOk = tableOk('platform_settings');
    final zonesOk = tableOk('neighborhood_zones');

    final now = DateTime.now();
    final bidJobIds = {for (final b in svc.bids) b.jobId};

    final verifiedWorkers =
        svc.workers.where((w) => w.kycStatus == 'verified').length;
    final onlineWorkersList =
        svc.workers.where((w) => w.isOnline && !w.isSuspended).toList();
    final onlineWorkers = onlineWorkersList.length;
    final pendingKyc =
        svc.workers.where((w) => w.kycStatus == 'pending').length;
    final expiringSoonWorkers =
        svc.workers.where((w) => w.isPassExpiringSoon).length;
    final pendingPasses =
        svc.passTransactions.where((p) => p.status == 'pending').length;
    final verifiedPassRevenue = svc.passTransactions
        .where((p) => p.status == 'verified')
        .fold<int>(0, (sum, p) => sum + p.amountPkr);
    final openTickets =
        svc.supportTickets.where((t) => t.status != 'resolved').length;
    final openJobs = svc.jobs.where((j) => j.status == 'open').length;
    final activeJobs = svc.jobs.where((j) => j.isActive).length;
    final completedJobsCount =
        svc.jobs.where((j) => j.status == 'completed').length;
    final cancelledJobsCount =
        svc.jobs.where((j) => j.status == 'cancelled').length;
    final openNoBids10m = svc.jobs
        .where((j) =>
            j.status == 'open' &&
            !bidJobIds.contains(j.id) &&
            now.difference(j.createdAt).inMinutes >= 10)
        .length;
    final completedGmv = svc.jobs
        .where((j) => j.status == 'completed')
        .fold<int>(0, (sum, j) => sum + j.effectivePricePkr);
    final activeZonesCount = svc.zones.where((z) => z.isActive).length;

    final overviewSections = {
      'worker_profiles': 'Technicians',
      'job_requests': 'Jobs',
      'job_bids': 'Bids',
      'profiles': 'Customers',
      'pass_transactions': 'Passes',
      'support_tickets': 'SOS Tickets',
      'reviews': 'Reviews',
      'admin_notes': 'Notes',
      'broadcasts': 'Broadcasts',
      'neighborhood_zones': 'Zones',
      'platform_settings': 'Controls',
      'admin_audit_logs': 'Audit Log',
    };
    final sectionBanners = buildSectionErrorBanners(svc, overviewSections);

    final gmvPoints = _computeGmvSeries(svc.jobs, now);

    // Trade breakdown
    final tradeCounts = <String, int>{};
    for (final t in AdminConfig.trades) {
      tradeCounts[t.id] = 0;
    }
    for (final j in svc.jobs) {
      tradeCounts[j.trade] = (tradeCounts[j.trade] ?? 0) + 1;
    }
    final tradeBars = tradeCounts.entries
        .map((e) => _TradeBarData(
              label: e.key,
              count: e.value,
            ))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    // Live Dispatch Feed filtering & pagination
    final q = _feedSearch.trim().toLowerCase();
    final filteredFeed = svc.jobs.where((j) {
      if (_feedSegment == 1 && j.status != 'open') return false;
      if (_feedSegment == 2 && j.status != 'assigned') return false;
      if (_feedSegment == 3 && j.status != 'arriving') return false;
      if (_feedSegment == 4 && j.status != 'completed') return false;
      if (_feedSegment == 5 && j.status != 'cancelled') return false;
      if (q.isEmpty) return true;
      return j.titleEn.toLowerCase().contains(q) ||
          j.customerName.toLowerCase().contains(q) ||
          j.neighborhoodId.toLowerCase().contains(q) ||
          j.trade.toLowerCase().contains(q) ||
          j.id.toLowerCase().contains(q);
    }).toList();

    final totalPages = math.max(1, (filteredFeed.length / _pageSize).ceil());
    final currentPage = _feedPage.clamp(0, totalPages - 1);
    final startIdx = currentPage * _pageSize;
    final endIdx = math.min(filteredFeed.length, startIdx + _pageSize);
    final pageRows = filteredFeed.isEmpty
        ? const <AdminJob>[]
        : filteredFeed.sublist(startIdx, endIdx);

    final checklistItems = [
      _ChecklistRowData(
        step: 1,
        title: 'CNIC KYC Queue Clear',
        badge: !workersOk
            ? 'Load failed — Retry'
            : (pendingKyc == 0 ? 'Done' : 'Waiting • $pendingKyc pending'),
        done: workersOk && pendingKyc == 0,
        failed: !workersOk,
        actionLabel: pendingKyc == 0 ? 'View' : 'Review KYC',
        onTap: () => widget.onJumpToTechnicians(pendingKyc > 0 ? 1 : 0),
      ),
      _ChecklistRowData(
        step: 2,
        title: 'Zero-Cut Pass Receipts Verified',
        badge: !passesOk
            ? 'Load failed — Retry'
            : (pendingPasses == 0 ? 'Done' : 'Waiting • $pendingPasses pending'),
        done: passesOk && pendingPasses == 0,
        failed: !passesOk,
        actionLabel: pendingPasses == 0 ? 'View' : 'Verify Passes',
        onTap: () => widget.onJumpToPasses(0),
      ),
      _ChecklistRowData(
        step: 3,
        title: 'Online Technicians Active',
        badge: !workersOk
            ? 'Load failed — Retry'
            : (onlineWorkers > 0
                ? 'Done • $onlineWorkers online'
                : 'Offline • 0 active'),
        done: workersOk && onlineWorkers > 0,
        failed: !workersOk,
        actionLabel: 'Technicians',
        onTap: () => widget.onJumpToTechnicians(0),
      ),
      _ChecklistRowData(
        step: 4,
        title: 'Support & SOS Inbox Resolved',
        badge: !ticketsOk
            ? 'Load failed — Retry'
            : (openTickets == 0
                ? 'Done'
                : 'Action needed • $openTickets open'),
        done: ticketsOk && openTickets == 0,
        failed: !ticketsOk,
        actionLabel: openTickets == 0 ? 'View' : 'Resolve SOS',
        onTap: () => widget.onJumpToReviewsSos(1),
      ),
      _ChecklistRowData(
        step: 5,
        title: '10s Auto-Dispatch Enabled',
        badge: !settingsOk
            ? 'Load failed — Retry'
            : (svc.platformSettings.autoDispatchEnabled
                ? 'On • ${svc.platformSettings.dispatchTurnSeconds}s'
                : 'Paused'),
        done: settingsOk && svc.platformSettings.autoDispatchEnabled,
        failed: !settingsOk,
        actionLabel: 'Controls',
        onTap: widget.onJumpToControls,
      ),
      _ChecklistRowData(
        step: 6,
        title: 'Active Pilot Sectors Configured',
        badge: !zonesOk
            ? 'Load failed — Retry'
            : (activeZonesCount > 0
                ? 'Active • $activeZonesCount zones'
                : 'No active zones'),
        done: zonesOk && activeZonesCount > 0,
        failed: !zonesOk,
        actionLabel: 'Zones',
        onTap: widget.onJumpToZonesTrades,
      ),
    ];
    final doneCount = checklistItems.where((c) => c.done).length;
    final settings = svc.platformSettings;

    // Field map points
    final zoneById = {for (final z in svc.zones) z.id: z};
    final openOrActiveJobs =
        svc.jobs.where((j) => j.status == 'open' || j.isActive).toList();
    final mapMarkers = <_MapRadarPin>[
      for (final w in onlineWorkersList)
        _MapRadarPin(
          label: w.fullName.split(' ').first,
          lat: w.lat,
          lng: w.lng,
          isWorker: true,
        ),
      for (final j in openOrActiveJobs)
        _MapRadarPin(
          label: j.customerName.split(' ').first,
          lat: j.lat ??
              zoneById[j.neighborhoodId]?.lat ??
              AdminConfig.defaultCenterLat,
          lng: j.lng ??
              zoneById[j.neighborhoodId]?.lng ??
              AdminConfig.defaultCenterLng,
          isWorker: false,
        ),
    ];

    final syncedLabel = svc.lastSyncAt != null
        ? formatShortDate(svc.lastSyncAt!)
        : (svc.isDemoMode ? 'Demo Snapshot' : 'Not synced yet');

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...sectionBanners,
        if (sectionBanners.isNotEmpty) const SizedBox(height: 12),

        // HEADER
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'USTADPLACE OPERATIONS CONSOLE',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AdminPalette.orange,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Command Center',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.ink,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Task-driven triage for UstadPlace Customer & Pro apps · Synced $syncedLabel',
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminPalette.mutedInk,
                  ),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                svc.isLive
                    ? AdminStatusPill.emerald('LIVE')
                    : (svc.isDemoMode
                        ? AdminStatusPill.amber('DEMO')
                        : AdminStatusPill.rose('OFFLINE')),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  onPressed: svc.isLoading ? null : () => svc.refreshSnapshot(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AdminPalette.card,
                    side: BorderSide(color: AdminPalette.hairlineStrong),
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  icon: const Icon(Icons.refresh, size: 15),
                  label: const Text('Refresh all'),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 18),

        // NEEDS MY ACTION NOW
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'NEEDS MY ACTION NOW',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.9,
                  color: AdminPalette.mutedInk,
                ),
              ),
            ),
            const Text(
              'Click any item to open filtered queue',
              style: TextStyle(fontSize: 11, color: AdminPalette.sidebarMuted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _TriageActionCard(
                icon: Icons.verified_user_outlined,
                title: 'KYC Verification Pending',
                subtitle: 'Technicians awaiting CNIC front/back & selfie review',
                countText: workersOk ? '$pendingKyc' : 'Err',
                ctaLabel: 'Inspect queue →',
                accent: !workersOk
                    ? AdminPalette.rose
                    : (pendingKyc > 0
                        ? AdminPalette.amber
                        : AdminPalette.mutedInk),
                highlighted: pendingKyc > 0 || !workersOk,
                onTap: () => widget.onJumpToTechnicians(1),
              ),
              _TriageActionCard(
                icon: Icons.payments_outlined,
                title: 'Pass Payments Pending Approval',
                subtitle:
                    'JazzCash / EasyPaisa / NayaPay receipts awaiting check',
                countText: passesOk ? '$pendingPasses' : 'Err',
                ctaLabel: 'Inspect queue →',
                accent: !passesOk
                    ? AdminPalette.rose
                    : (pendingPasses > 0
                        ? AdminPalette.orange
                        : AdminPalette.mutedInk),
                highlighted: pendingPasses > 0 || !passesOk,
                onTap: () => widget.onJumpToPasses(0),
              ),
              _TriageActionCard(
                icon: Icons.sos_outlined,
                title: 'Open SOS & Safety Tickets',
                subtitle:
                    'Unresolved SOS alerts or customer/tech support issues',
                countText: ticketsOk ? '$openTickets' : 'Err',
                ctaLabel: 'Inspect queue →',
                accent: !ticketsOk || openTickets > 0
                    ? AdminPalette.rose
                    : AdminPalette.mutedInk,
                highlighted: openTickets > 0 || !ticketsOk,
                onTap: () => widget.onJumpToReviewsSos(1),
              ),
              _TriageActionCard(
                icon: Icons.credit_card_outlined,
                title: 'Passes Expiring Within 48h',
                subtitle:
                    'Verified technicians about to lose Zero-Cut bidding access',
                countText: workersOk ? '$expiringSoonWorkers' : 'Err',
                ctaLabel: 'Inspect queue →',
                accent: !workersOk
                    ? AdminPalette.rose
                    : (expiringSoonWorkers > 0
                        ? AdminPalette.teal
                        : AdminPalette.mutedInk),
                highlighted: expiringSoonWorkers > 0 || !workersOk,
                onTap: () => widget.onJumpToPasses(3),
              ),
              _TriageActionCard(
                icon: Icons.notifications_active_outlined,
                title: 'Open Jobs With No Bids (>10m)',
                subtitle:
                    'Customer requests older than 10 min with zero technician bids',
                countText: (jobsOk && bidsOk) ? '$openNoBids10m' : 'Err',
                ctaLabel: openNoBids10m > 0 ? 'Resolve queue →' : 'Inspect queue →',
                accent: !(jobsOk && bidsOk)
                    ? AdminPalette.rose
                    : (openNoBids10m > 0
                        ? AdminPalette.orange
                        : AdminPalette.mutedInk),
                highlighted: openNoBids10m > 0 || !(jobsOk && bidsOk),
                tintHighlightCard: openNoBids10m > 0 || !(jobsOk && bidsOk),
                onTap: widget.onJumpToLiveDispatch,
              ),
            ];

            final crossCount = constraints.maxWidth >= 1150
                ? 5
                : (constraints.maxWidth >= 720 ? 3 : 1);
            return _ResponsiveGrid(
              columns: crossCount,
              spacing: 10,
              children: cards,
            );
          },
        ),
        const SizedBox(height: 14),

        // 6 METRIC KPI CARDS (1:1 with screenshot)
        LayoutBuilder(
          builder: (context, constraints) {
            final kpis = [
              _AccentKpiCard(
                icon: Icons.verified_user_outlined,
                label: 'Verified Ustads',
                value: workersOk ? '$verifiedWorkers' : 'Error',
                subtitle: '${svc.workers.length} total registered tec...',
                accent: workersOk ? AdminPalette.emerald : AdminPalette.rose,
                softBg: workersOk ? AdminPalette.emeraldSoft : AdminPalette.roseSoft,
                onTap: () => widget.onJumpToTechnicians(2),
              ),
              _AccentKpiCard(
                icon: Icons.sensors,
                label: 'Online Now',
                value: workersOk ? '$onlineWorkers' : 'Error',
                subtitle: 'Active & unsuspended',
                accent: workersOk ? AdminPalette.sky : AdminPalette.rose,
                softBg: workersOk ? AdminPalette.skySoft : AdminPalette.roseSoft,
                onTap: () => widget.onJumpToTechnicians(0),
              ),
              _AccentKpiCard(
                icon: Icons.work_outline,
                label: 'Open Jobs',
                value: jobsOk ? '$openJobs' : 'Error',
                subtitle: 'Status = open (awaiting bids)',
                accent: jobsOk ? AdminPalette.orange : AdminPalette.rose,
                softBg: jobsOk ? AdminPalette.orangeSoft : AdminPalette.roseSoft,
                onTap: () => widget.onJumpToJobs(0),
              ),
              _AccentKpiCard(
                icon: Icons.handyman_outlined,
                label: 'Active Jobs',
                value: jobsOk ? '$activeJobs' : 'Error',
                subtitle: 'Assigned or arriving...',
                accent: jobsOk ? AdminPalette.sky : AdminPalette.rose,
                softBg: jobsOk ? AdminPalette.skySoft : AdminPalette.roseSoft,
                onTap: () => widget.onJumpToJobs(1),
              ),
              _AccentKpiCard(
                icon: Icons.account_balance_wallet_outlined,
                label: 'Completed GMV',
                value: jobsOk ? formatPkr(completedGmv) : 'Error',
                subtitle: 'Direct customer-to-tech...',
                accent: jobsOk ? AdminPalette.emerald : AdminPalette.rose,
                softBg: jobsOk ? AdminPalette.emeraldSoft : AdminPalette.roseSoft,
                onTap: () => widget.onJumpToJobs(2),
              ),
              _AccentKpiCard(
                icon: Icons.credit_card,
                label: 'Pass Revenue',
                value: passesOk ? formatPkr(verifiedPassRevenue) : 'Error',
                subtitle: 'Verified Zero-Cut Pass...',
                accent: passesOk ? AdminPalette.indigo : AdminPalette.rose,
                softBg: passesOk ? AdminPalette.indigoSoft : AdminPalette.roseSoft,
                onTap: widget.onJumpToRevenue,
              ),
            ];
            final crossCount = constraints.maxWidth >= 1180
                ? 6
                : (constraints.maxWidth >= 680 ? 3 : 2);
            return _ResponsiveGrid(
              columns: crossCount,
              spacing: 10,
              children: kpis,
            );
          },
        ),
        const SizedBox(height: 14),

        // MIDDLE ROW: Live Field Map + GMV by Day (7D / 30D / 90D / ALL)
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 900;
            final mapCard = _LiveFieldMapCard(
              markers: mapMarkers,
              zones: svc.zones,
              onlineCount: onlineWorkers,
              openJobCount: openOrActiveJobs.length,
              workersOk: workersOk,
              jobsOk: jobsOk,
              zoom: _mapZoom,
              mapModeIndex: _mapModeIndex,
              showAllZones: _mapAllZones,
              onSelectMapMode: (m) => setState(() => _mapModeIndex = m),
              onToggleAllZones: (v) => setState(() => _mapAllZones = v),
              onZoomIn: () => setState(() {
                _mapZoom = math.min(2.8, _mapZoom + 0.35);
              }),
              onZoomOut: () => setState(() {
                _mapZoom = math.max(0.7, _mapZoom - 0.35);
              }),
              onInspectTechnicians: () => widget.onJumpToTechnicians(0),
              onInspectJobs: () => widget.onJumpToJobs(0),
            );
            final gmvCard = _GmvByDayCard(
              points: gmvPoints,
              selectedRange: _gmvRange,
              onRangeChanged: (r) => setState(() => _gmvRange = r),
            );
            if (!twoCol) {
              return Column(
                children: [
                  mapCard,
                  const SizedBox(height: 14),
                  gmvCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 6, child: mapCard),
                const SizedBox(width: 14),
                Expanded(flex: 5, child: gmvCard),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // CHARTS ROW: Jobs by Status Donut + Jobs by Trade Horizontal Bars
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 900;
            final statusCard = _JobsByStatusDonutCard(
              openCount: openJobs,
              activeCount: activeJobs,
              completedCount: completedJobsCount,
              cancelledCount: cancelledJobsCount,
              jobsOk: jobsOk,
              onAllJobsTap: () => widget.onJumpToJobs(0),
              onSelectSegment: widget.onJumpToJobs,
            );
            final tradeCard = _JobsByTradeCard(
              bars: tradeBars,
              jobsOk: jobsOk,
              onZonesTradesTap: widget.onJumpToZonesTrades,
            );
            if (!twoCol) {
              return Column(
                children: [
                  statusCard,
                  const SizedBox(height: 14),
                  tradeCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: statusCard),
                const SizedBox(width: 14),
                Expanded(child: tradeCard),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // BOTTOM: LIVE DISPATCH FEED TABLE
        AdminCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Live Dispatch Feed',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AdminPalette.ink,
                          ),
                        ),
                        Text(
                          'Open jobs older than 24h are flagged as Stale with age (read-only)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AdminPalette.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => widget.onJumpToJobs(0),
                    child: const Text('Full Jobs Queue →'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 280,
                    child: TextField(
                      controller: _feedSearchCtrl,
                      onChanged: (v) => setState(() {
                        _feedSearch = v;
                        _feedPage = 0;
                      }),
                      decoration: const InputDecoration(
                        hintText: 'Search job title, customer name, trade, or ID...',
                        prefixIcon: Icon(Icons.search, size: 16),
                        isDense: true,
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final entry in const [
                          (0, 'All'),
                          (1, 'Open'),
                          (2, 'Assigned'),
                          (3, 'Arriving'),
                          (4, 'Completed'),
                          (5, 'Cancelled'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: InkWell(
                              onTap: () => setState(() {
                                _feedSegment = entry.$1;
                                _feedPage = 0;
                              }),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: _feedSegment == entry.$1
                                      ? AdminPalette.ink
                                      : AdminPalette.subtleSurface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: _feedSegment == entry.$1
                                        ? AdminPalette.ink
                                        : AdminPalette.hairline,
                                  ),
                                ),
                                child: Text(
                                  entry.$2,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: _feedSegment == entry.$1
                                        ? AdminPalette.canvas
                                        : AdminPalette.mutedInk,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _savedFilterSummary =
                            'Saved: ${const ['All', 'Open', 'Assigned', 'Arriving', 'Completed', 'Cancelled'][_feedSegment]}${q.isEmpty ? '' : ' • "$q"'}';
                      });
                      showAdminFeedback(
                        context,
                        AdminActionResult(
                          ok: true,
                          message: _savedFilterSummary,
                        ),
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.bookmark_border, size: 15),
                    label: const Text('Save filter'),
                  ),
                  OutlinedButton.icon(
                    onPressed:
                        filteredFeed.isEmpty ? null : () => _exportDispatchCsv(filteredFeed),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    icon: const Icon(Icons.download_outlined, size: 15),
                    label: const Text('Export CSV'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (pageRows.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  decoration: BoxDecoration(
                    color: AdminPalette.obsidian,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AdminPalette.hairline),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.inbox_outlined,
                          size: 28, color: AdminPalette.mutedInk),
                      SizedBox(height: 6),
                      Text(
                        'No jobs match current feed filter',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (context, tableConstraints) {
                    final tableWidth =
                        math.max(740.0, tableConstraints.maxWidth);
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: tableWidth,
                        child: Table(
                          columnWidths: const {
                            0: FlexColumnWidth(3.2),
                            1: FlexColumnWidth(1.3),
                            2: FlexColumnWidth(1.2),
                            3: FlexColumnWidth(1.2),
                            4: FlexColumnWidth(1.5),
                          },
                          defaultVerticalAlignment:
                              TableCellVerticalAlignment.middle,
                          children: [
                            TableRow(
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(color: AdminPalette.hairline),
                                ),
                              ),
                              children: [
                                _TableHeaderCell('JOB REQUEST'),
                                _TableHeaderCell('TRADE'),
                                _TableHeaderCell('VALUE'),
                                _TableHeaderCell('STATUS'),
                                _TableHeaderCell('POSTED'),
                              ],
                            ),
                            for (final j in pageRows)
                              TableRow(
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                        color: AdminPalette.hairline),
                                  ),
                                ),
                                children: [
                                  InkWell(
                                    onTap: () => _openJobDrawer(j),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 8,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                j.titleEn,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AdminPalette.ink,
                                                ),
                                              ),
                                              if (j.status == 'open' &&
                                                  now
                                                          .difference(
                                                              j.createdAt)
                                                          .inHours >=
                                                      24)
                                                AdminStatusPill.amber(
                                                  _staleTag(j.createdAt, now),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${j.customerName} • ${j.neighborhoodId}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: AdminPalette.mutedInk,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _openJobDrawer(j),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      child: Text(
                                        AdminConfig.tradeLabel(j.trade),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AdminPalette.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _openJobDrawer(j),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      child: Text(
                                        formatPkr(j.effectivePricePkr),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: AdminPalette.ink,
                                        ),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _openJobDrawer(j),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: _jobStatusPill(j.status),
                                      ),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: () => _openJobDrawer(j),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 10),
                                      child: Text(
                                        formatShortDate(j.createdAt),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: AdminPalette.mutedInk,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              if (filteredFeed.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Showing ${startIdx + 1}–$endIdx of ${filteredFeed.length}',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous page',
                          onPressed: currentPage > 0
                              ? () => setState(() => _feedPage = currentPage - 1)
                              : null,
                          icon: const Icon(Icons.chevron_left, size: 18),
                        ),
                        Text(
                          'Page ${currentPage + 1} / $totalPages',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AdminPalette.ink,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next page',
                          onPressed: currentPage + 1 < totalPages
                              ? () => setState(() => _feedPage = currentPage + 1)
                              : null,
                          icon: const Icon(Icons.chevron_right, size: 18),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // OPERATIONS CHECKLIST & QUICK AUTOMATION CONTROLS
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 900;
            final checklistCard = AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Operations checklist',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AdminPalette.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        children: [
                          for (final item in checklistItems)
                            Container(
                              width: 14,
                              height: 5,
                              margin: const EdgeInsets.only(right: 3),
                              decoration: BoxDecoration(
                                color: item.failed
                                    ? AdminPalette.rose
                                    : (item.done
                                        ? AdminPalette.emerald
                                        : AdminPalette.hairlineStrong),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          const SizedBox(width: 4),
                          Text(
                            '$doneCount/${checklistItems.length}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AdminPalette.mutedInk,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (int i = 0; i < checklistItems.length; i++) ...[
                    _ChecklistTile(item: checklistItems[i]),
                    if (i < checklistItems.length - 1) const SizedBox(height: 8),
                  ],
                ],
              ),
            );

            final automationCard = AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Quick Automation Controls',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AdminPalette.ink,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onJumpToControls,
                        child: const Text('All Controls'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  AdminOnOffRow(
                    icon: Icons.bolt_outlined,
                    title:
                        'Auto-dispatch (${settings.dispatchTurnSeconds}s turn)',
                    subtitle: 'Controls UstadPlace Pro ring priority queue',
                    value: settings.autoDispatchEnabled,
                    busy: _savingSwitch,
                    onChanged: (v) => _toggleSetting(
                      'Auto-dispatch ${v ? "ON" : "OFF"}',
                      settings.copyWith(autoDispatchEnabled: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AdminOnOffRow(
                    icon: Icons.verified_user_outlined,
                    title: 'Require verified CNIC KYC before bidding',
                    subtitle: 'Only approved technicians can submit bids',
                    value: settings.requireKycForBidding,
                    busy: _savingSwitch,
                    onChanged: (v) => _toggleSetting(
                      'Require KYC ${v ? "ON" : "OFF"}',
                      settings.copyWith(requireKycForBidding: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AdminOnOffRow(
                    icon: Icons.card_membership_outlined,
                    title: 'Require active Zero-Commission Pass to bid',
                    subtitle:
                        'Weekly ${formatPkr(settings.weeklyPassPricePkr)} / Monthly ${formatPkr(settings.monthlyPassPricePkr)}',
                    value: settings.requirePassForBidding,
                    busy: _savingSwitch,
                    onChanged: (v) => _toggleSetting(
                      'Require Pass ${v ? "ON" : "OFF"}',
                      settings.copyWith(requirePassForBidding: v),
                    ),
                  ),
                ],
              ),
            );

            if (!twoCol) {
              return Column(
                children: [
                  checklistCard,
                  const SizedBox(height: 14),
                  automationCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: checklistCard),
                const SizedBox(width: 14),
                Expanded(child: automationCard),
              ],
            );
          },
        ),
        const SizedBox(height: 14),

        // LIVE TECHNICIAN DUTY & RECENT ADMIN AUDIT LOG
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 900;
            final dutyCard = AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Live App Duty & Field Sync',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AdminPalette.ink,
                          ),
                        ),
                      ),
                      AdminStatusPill.emerald('4s Live Sync'),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (svc.liveActivity.isEmpty)
                    Text(
                      'Waiting for UstadPlace Pro & Customer app updates.',
                      style: TextStyle(
                          fontSize: 12, color: AdminPalette.mutedInk),
                    )
                  else
                    for (final ev in svc.liveActivity.take(6))
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AdminPalette.obsidian,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminPalette.hairline),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              margin: const EdgeInsets.only(right: 9),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: ev.action.contains('online')
                                    ? AdminPalette.emerald
                                    : (ev.action.contains('offline')
                                        ? AdminPalette.rose
                                        : AdminPalette.orange),
                              ),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${ev.actorName} • ${ev.action}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AdminPalette.ink,
                                    ),
                                  ),
                                  Text(
                                    '${ev.reason} • ${ev.detail}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AdminPalette.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatShortDate(ev.createdAt),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AdminPalette.sidebarMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            );

            final auditCard = AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Recent Admin Audit Log',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AdminPalette.ink,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: widget.onJumpToAuditLog,
                        child: const Text('Full Audit Log →'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (svc.auditLogs.isEmpty)
                    Text(
                      'No admin actions logged yet.',
                      style: TextStyle(
                          fontSize: 12, color: AdminPalette.mutedInk),
                    )
                  else
                    for (final log in svc.auditLogs.take(6))
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AdminPalette.obsidian,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminPalette.hairline),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${log.action} • ${log.targetType}:${log.targetId}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AdminPalette.ink,
                                    ),
                                  ),
                                  Text(
                                    'By ${log.actorName}${log.reason.isNotEmpty ? ' • ${log.reason}' : ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AdminPalette.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatShortDate(log.createdAt),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AdminPalette.sidebarMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            );

            if (!twoCol) {
              return Column(
                children: [
                  dutyCard,
                  const SizedBox(height: 14),
                  auditCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: dutyCard),
                const SizedBox(width: 14),
                Expanded(child: auditCard),
              ],
            );
          },
        ),
      ],
    );
  }

  String _shortWeekday(int weekday) {
    switch (weekday) {
      case DateTime.monday:
        return 'Mon';
      case DateTime.tuesday:
        return 'Tue';
      case DateTime.wednesday:
        return 'Wed';
      case DateTime.thursday:
        return 'Thu';
      case DateTime.friday:
        return 'Fri';
      case DateTime.saturday:
        return 'Sat';
      default:
        return 'Sun';
    }
  }

  String _shortMonth(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[(month - 1).clamp(0, 11)];
  }
}

class _ResponsiveGrid extends StatelessWidget {
  final int columns;
  final double spacing;
  final List<Widget> children;

  const _ResponsiveGrid({
    required this.columns,
    required this.spacing,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (int i = 0; i < children.length; i += columns) {
      final slice = children.sublist(
        i,
        math.min(i + columns, children.length),
      );
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int j = 0; j < columns; j++) ...[
                if (j > 0) SizedBox(width: spacing),
                Expanded(
                  child: j < slice.length ? slice[j] : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
      if (i + columns < children.length) {
        rows.add(SizedBox(height: spacing));
      }
    }
    return Column(children: rows);
  }
}

class _TriageActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String countText;
  final String ctaLabel;
  final Color accent;
  final bool highlighted;
  final bool tintHighlightCard;
  final VoidCallback onTap;

  const _TriageActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.countText,
    required this.ctaLabel,
    required this.accent,
    required this.highlighted,
    this.tintHighlightCard = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tintHighlightCard
              ? (AdminPalette.isDark
                  ? const Color(0xFF211016)
                  : AdminPalette.orangeSoft)
              : AdminPalette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: tintHighlightCard
                ? (AdminPalette.isDark
                    ? AdminPalette.roseBorder
                    : AdminPalette.orangeBorder)
                : (highlighted
                    ? accent.withValues(alpha: 0.45)
                    : AdminPalette.hairline),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AdminPalette.subtleSurface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AdminPalette.hairlineStrong),
                  ),
                  child: Icon(icon, size: 15, color: accent),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: highlighted
                        ? accent.withValues(alpha: 0.22)
                        : AdminPalette.subtleSurface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: highlighted ? accent : AdminPalette.hairlineStrong,
                    ),
                  ),
                  child: Text(
                    countText,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: highlighted ? accent : AdminPalette.ink,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: AdminPalette.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: AdminPalette.mutedInk,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              ctaLabel,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AdminPalette.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccentKpiCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String subtitle;
  final Color accent;
  final Color softBg;
  final VoidCallback onTap;

  const _AccentKpiCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.accent,
    required this.softBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AdminPalette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AdminPalette.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AdminPalette.mutedInk,
                    ),
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: softBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 15, color: accent),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AdminPalette.ink,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                color: AdminPalette.sidebarMuted,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              height: 2.5,
              width: 72,
              decoration: BoxDecoration(
                color: accent,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Open queue →',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AdminPalette.orange,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MapRadarPin {
  final String label;
  final double lat;
  final double lng;
  final bool isWorker;

  const _MapRadarPin({
    required this.label,
    required this.lat,
    required this.lng,
    required this.isWorker,
  });
}

class _LiveFieldMapCard extends StatelessWidget {
  final List<_MapRadarPin> markers;
  final List<AdminZone> zones;
  final int onlineCount;
  final int openJobCount;
  final bool workersOk;
  final bool jobsOk;
  final double zoom;
  final int mapModeIndex; // 0=Google Map, 1=Google Satellite, 2=Radar
  final bool showAllZones;
  final ValueChanged<int> onSelectMapMode;
  final ValueChanged<bool> onToggleAllZones;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onInspectTechnicians;
  final VoidCallback onInspectJobs;

  const _LiveFieldMapCard({
    required this.markers,
    required this.zones,
    required this.onlineCount,
    required this.openJobCount,
    required this.workersOk,
    required this.jobsOk,
    required this.zoom,
    required this.mapModeIndex,
    required this.showAllZones,
    required this.onSelectMapMode,
    required this.onToggleAllZones,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onInspectTechnicians,
    required this.onInspectJobs,
  });

  bool get _isFlutterTest => WidgetsBinding.instance.runtimeType
      .toString()
      .contains('TestWidgetsFlutterBinding');

  LatLng _computeCenter() {
    final activeZones = zones.where((z) => z.isActive).toList();
    final targetZones =
        showAllZones ? zones : (activeZones.isNotEmpty ? activeZones : zones);
    final pts = <LatLng>[
      for (final m in markers) LatLng(m.lat, m.lng),
      for (final z in targetZones) LatLng(z.lat, z.lng),
    ];
    if (pts.isEmpty) {
      return const LatLng(
        AdminConfig.defaultCenterLat,
        AdminConfig.defaultCenterLng,
      );
    }
    final avgLat = pts.fold<double>(0, (s, p) => s + p.latitude) / pts.length;
    final avgLng = pts.fold<double>(0, (s, p) => s + p.longitude) / pts.length;
    return LatLng(avgLat, avgLng);
  }

  @override
  Widget build(BuildContext context) {
    final center = _computeCenter();
    final activeZoneCount = zones.where((z) => z.isActive).length;

    return AdminCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Icon(Icons.near_me_outlined,
                          size: 14, color: AdminPalette.mutedInk),
                      Text(
                        'Live Field Map — Online Technicians & Open Jobs',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AdminPalette.ink,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${workersOk ? onlineCount : "Err"} online · ${jobsOk ? openJobCount : "Err"} open/active jobs · $activeZoneCount/${zones.length} active sectors',
                    style: TextStyle(
                      fontSize: 11,
                      color: AdminPalette.mutedInk,
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  InkWell(
                    onTap: onInspectTechnicians,
                    borderRadius: BorderRadius.circular(999),
                    child: _DarkMapLegendDot(
                      color: AdminPalette.emerald,
                      label:
                          'Online Ustad (${workersOk ? onlineCount : "Err"})',
                    ),
                  ),
                  InkWell(
                    onTap: onInspectJobs,
                    borderRadius: BorderRadius.circular(999),
                    child: _DarkMapLegendDot(
                      color: AdminPalette.orange,
                      label: 'Open Job (${jobsOk ? openJobCount : "Err"})',
                    ),
                  ),
                  _MapModeToggleBtn(
                    label: 'Google Map',
                    active: mapModeIndex == 0,
                    onTap: () => onSelectMapMode(0),
                  ),
                  _MapModeToggleBtn(
                    label: 'Satellite',
                    active: mapModeIndex == 1,
                    onTap: () => onSelectMapMode(1),
                  ),
                  _MapModeToggleBtn(
                    label: 'Radar',
                    active: mapModeIndex == 2,
                    onTap: () => onSelectMapMode(2),
                  ),
                  _MapModeToggleBtn(
                    label: showAllZones ? 'All Areas' : 'Active Areas',
                    active: showAllZones,
                    onTap: () => onToggleAllZones(!showAllZones),
                  ),
                  _MapZoomBtn(label: '+', onTap: onZoomIn),
                  _MapZoomBtn(label: '−', onTap: onZoomOut),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              height: 265,
              width: double.infinity,
              decoration: BoxDecoration(
                color: AdminPalette.mapCanvas,
                border: Border.all(color: AdminPalette.hairline),
                borderRadius: BorderRadius.circular(12),
              ),
              child: (mapModeIndex != 2 && !_isFlutterTest)
                  ? FlutterMap(
                      key: ValueKey(
                          'gmap-$mapModeIndex-$showAllZones-${zoom.toStringAsFixed(1)}'),
                      options: MapOptions(
                        initialCenter: center,
                        initialZoom:
                            (showAllZones ? 11.4 : 13.4) + (zoom - 1.0) * 1.4,
                      ),
                      children: [
                        TileLayer(
                          urlTemplate: mapModeIndex == 1
                              ? 'https://mt{s}.google.com/vt/lyrs=y&x={x}&y={y}&z={z}'
                              : 'https://mt{s}.google.com/vt/lyrs=m&x={x}&y={y}&z={z}',
                          subdomains: const ['0', '1', '2', '3'],
                          userAgentPackageName: AdminConfig.bundleId,
                        ),
                        CircleLayer(
                          circles: [
                            for (final z in zones)
                              if (showAllZones || z.isActive)
                                CircleMarker(
                                  point: LatLng(z.lat, z.lng),
                                  radius: z.isActive ? 240 : 180,
                                  useRadiusInMeter: true,
                                  color: (z.isActive
                                          ? AdminPalette.teal
                                          : AdminPalette.sidebarMuted)
                                      .withValues(alpha: 0.16),
                                  borderColor: z.isActive
                                      ? AdminPalette.teal
                                      : AdminPalette.sidebarMuted,
                                  borderStrokeWidth: 1.2,
                                ),
                          ],
                        ),
                        MarkerLayer(
                          markers: [
                            for (int i = 0; i < markers.length; i++)
                              Marker(
                                point: LatLng(
                                  markers[i].lat +
                                      math.sin(i * 1.7) * 0.00045,
                                  markers[i].lng +
                                      math.cos(i * 1.7) * 0.00055,
                                ),
                                width: 108,
                                height: 30,
                                child: GestureDetector(
                                  onTap: markers[i].isWorker
                                      ? onInspectTechnicians
                                      : onInspectJobs,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: markers[i].isWorker
                                          ? AdminPalette.emerald
                                          : AdminPalette.orangeDark,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                          color: Colors.white, width: 1.6),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black38,
                                          blurRadius: 6,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        markers[i].label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    )
                  : CustomPaint(
                      painter: _FieldRadarPainter(
                        markers: markers,
                        zones: zones,
                        zoom: zoom,
                        showAllZones: showAllZones,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapModeToggleBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _MapModeToggleBtn({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: active ? AdminPalette.orangeSoft : AdminPalette.subtleSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: active
                ? AdminPalette.orangeBorder
                : AdminPalette.hairlineStrong,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: active ? AdminPalette.orange : AdminPalette.mutedInk,
          ),
        ),
      ),
    );
  }
}

class _MapZoomBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _MapZoomBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        width: 24,
        height: 24,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AdminPalette.subtleSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AdminPalette.hairlineStrong),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AdminPalette.ink,
          ),
        ),
      ),
    );
  }
}

class _DarkMapLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _DarkMapLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: AdminPalette.subtleSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AdminPalette.hairlineStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: AdminPalette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldRadarPainter extends CustomPainter {
  final List<_MapRadarPin> markers;
  final List<AdminZone> zones;
  final double zoom;
  final bool showAllZones;

  const _FieldRadarPainter({
    required this.markers,
    required this.zones,
    required this.zoom,
    required this.showAllZones,
  });

  String _shortZoneName(String raw) {
    return raw
        .replaceAll('Gulistan-e-Johar Block ', 'Johar B.')
        .replaceAll('Gulshan-e-Iqbal Block ', 'Gulshan ')
        .replaceAll('North Nazimabad Block ', 'N.Nazimabad ');
  }

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Subtle grid lines
    final gridPaint = Paint()
      ..color = const Color(0xFF1E293B).withValues(alpha: 0.55)
      ..strokeWidth = 1;
    for (int i = 1; i < 6; i++) {
      final dx = size.width * (i / 6);
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
    }
    for (int j = 1; j < 4; j++) {
      final dy = size.height * (j / 4);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    // Concentric radar rings
    final maxR = math.min(size.width, size.height) * 0.44;
    for (final entry in const [
      (0.38, AdminPalette.orange),
      (0.70, AdminPalette.sky),
      (1.00, Color(0xFF334155)),
    ]) {
      canvas.drawCircle(
        center,
        maxR * entry.$1,
        Paint()
          ..color = entry.$2.withValues(alpha: 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
    }

    final activeZones = zones.where((z) => z.isActive).toList();
    final scopeZones =
        showAllZones ? zones : (activeZones.isNotEmpty ? activeZones : zones);

    final lats = <double>[
      for (final m in markers) m.lat,
      for (final z in scopeZones) z.lat,
    ];
    final lngs = <double>[
      for (final m in markers) m.lng,
      for (final z in scopeZones) z.lng,
    ];
    double minLat = lats.isEmpty
        ? AdminConfig.defaultCenterLat - 0.02
        : lats.reduce(math.min);
    double maxLat = lats.isEmpty
        ? AdminConfig.defaultCenterLat + 0.02
        : lats.reduce(math.max);
    double minLng = lngs.isEmpty
        ? AdminConfig.defaultCenterLng - 0.03
        : lngs.reduce(math.min);
    double maxLng = lngs.isEmpty
        ? AdminConfig.defaultCenterLng + 0.03
        : lngs.reduce(math.max);

    final midLat = (minLat + maxLat) / 2;
    final midLng = (minLng + maxLng) / 2;
    final halfSpanLat = math.max(0.014, ((maxLat - minLat) / 2) * 1.15) / zoom;
    final halfSpanLng = math.max(0.018, ((maxLng - minLng) / 2) * 1.15) / zoom;

    minLat = midLat - halfSpanLat;
    maxLat = midLat + halfSpanLat;
    minLng = midLng - halfSpanLng;
    maxLng = midLng + halfSpanLng;

    Offset project(double lat, double lng) {
      const pad = 34.0;
      final nx = (lng - minLng) / (maxLng - minLng);
      final ny = 1.0 - (lat - minLat) / (maxLat - minLat);
      return Offset(
        pad + nx.clamp(0.0, 1.0) * (size.width - pad * 2),
        pad + ny.clamp(0.0, 1.0) * (size.height - pad * 2),
      );
    }

    // Zone dots & de-cluttered short labels
    final placedLabelCenters = <Offset>[];
    for (final z in scopeZones) {
      final pt = project(z.lat, z.lng);
      canvas.drawCircle(
        pt,
        z.isActive ? 3.2 : 2.2,
        Paint()
          ..color = z.isActive
              ? AdminPalette.teal.withValues(alpha: 0.75)
              : AdminPalette.sidebarMuted.withValues(alpha: 0.55),
      );

      final overlaps = placedLabelCenters.any(
        (existing) =>
            (existing.dx - pt.dx).abs() < 64 && (existing.dy - pt.dy).abs() < 16,
      );
      if (!overlaps) {
        placedLabelCenters.add(pt);
        _drawText(
          canvas,
          _shortZoneName(z.nameEn),
          pt + const Offset(5, -6),
          TextStyle(
            fontSize: 9,
            fontWeight: z.isActive ? FontWeight.w700 : FontWeight.w500,
            color: z.isActive
                ? AdminPalette.teal.withValues(alpha: 0.9)
                : AdminPalette.sidebarMuted,
          ),
        );
      }
    }

    // Live markers with deterministic collision spread so overlapping points stay visible
    final placedPinOffsets = <Offset>[];
    for (int i = 0; i < markers.length; i++) {
      final m = markers[i];
      var pt = project(m.lat, m.lng);
      int tries = 0;
      while (tries < 8 &&
          placedPinOffsets.any((o) => (o - pt).distance < 22)) {
        final angle = tries * 1.35 + (m.isWorker ? 0.4 : 2.1);
        final dist = 20.0 + (tries * 4);
        pt = Offset(
          (pt.dx + math.cos(angle) * dist).clamp(24.0, size.width - 78.0),
          (pt.dy + math.sin(angle) * dist).clamp(18.0, size.height - 18.0),
        );
        tries++;
      }
      placedPinOffsets.add(pt);

      final color = m.isWorker ? AdminPalette.emerald : AdminPalette.orange;
      canvas.drawCircle(
        pt,
        12,
        Paint()..color = color.withValues(alpha: 0.22),
      );
      canvas.drawCircle(pt, 5, Paint()..color = color);
      if (i < 12) {
        final tp = TextPainter(
          text: TextSpan(
            text: m.label,
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '...',
        )..layout(maxWidth: 76);
        final tagRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(pt.dx + 6, pt.dy - 10, tp.width + 10, tp.height + 4),
          const Radius.circular(999),
        );
        canvas.drawRRect(tagRect, Paint()..color = color);
        tp.paint(canvas, Offset(pt.dx + 11, pt.dy - 8));
      }
    }

    if (markers.isEmpty) {
      _drawText(
        canvas,
        'No online technicians or active jobs to plot right now',
        center - const Offset(130, 6),
        const TextStyle(fontSize: 11, color: AdminPalette.sidebarMuted),
      );
    }
  }

  void _drawText(Canvas canvas, String text, Offset offset, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: 110);
    tp.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _FieldRadarPainter oldDelegate) =>
      oldDelegate.markers != markers ||
      oldDelegate.zones != zones ||
      oldDelegate.zoom != zoom ||
      oldDelegate.showAllZones != showAllZones;
}

class _DayGmvPoint {
  final String label;
  final int amountPkr;

  const _DayGmvPoint({required this.label, required this.amountPkr});
}

class _GmvByDayCard extends StatelessWidget {
  final List<_DayGmvPoint> points;
  final String selectedRange;
  final ValueChanged<String> onRangeChanged;

  const _GmvByDayCard({
    required this.points,
    required this.selectedRange,
    required this.onRangeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'GMV by Day (${selectedRange.toLowerCase()})',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AdminPalette.ink,
                      ),
                    ),
                    Text(
                      'Completed job PKR volume',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: AdminPalette.mutedInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: AdminPalette.obsidian,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AdminPalette.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final r in const ['7D', '30D', '90D', 'ALL'])
                      InkWell(
                        onTap: () => onRangeChanged(r),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: selectedRange == r
                                ? AdminPalette.subtleSurface
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            r,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: selectedRange == r
                                  ? AdminPalette.ink
                                  : AdminPalette.sidebarMuted,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 215,
            width: double.infinity,
            child: CustomPaint(
              painter: _GmvBarChartPainter(
                points: points,
                gridColor: AdminPalette.hairline,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GmvBarChartPainter extends CustomPainter {
  final List<_DayGmvPoint> points;
  final Color gridColor;

  const _GmvBarChartPainter({
    required this.points,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    final maxVal = math.max(
      100,
      points.map((p) => p.amountPkr).reduce(math.max),
    );
    const leftPad = 34.0;
    const bottomPad = 24.0;
    const topPad = 12.0;
    final chartW = size.width - leftPad;
    final chartH = size.height - bottomPad - topPad;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (int i = 0; i <= 4; i++) {
      final y = topPad + chartH * (i / 4);
      canvas.drawLine(Offset(leftPad, y), Offset(size.width, y), gridPaint);
      final tickVal = ((maxVal * (4 - i)) / 4).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '$tickVal',
          style: const TextStyle(
            fontSize: 9.5,
            color: AdminPalette.sidebarMuted,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - 6));
    }

    final slotW = chartW / points.length;
    final barW = math.max(3.0, math.min(24.0, slotW * 0.6));
    final labelStep = math.max(1, (points.length / 8).ceil());

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      if (p.amountPkr > 0) {
        final ratio = p.amountPkr / maxVal;
        final barH = math.max(4.0, chartH * ratio);
        final left = leftPad + i * slotW + (slotW - barW) / 2;
        final top = topPad + chartH - barH;
        final rect = RRect.fromRectAndCorners(
          Rect.fromLTWH(left, top, barW, barH),
          topLeft: const Radius.circular(4),
          topRight: const Radius.circular(4),
        );
        canvas.drawRRect(rect, Paint()..color = AdminPalette.orange);
      }

      if (i % labelStep == 0 || i == points.length - 1) {
        _paintCenteredText(
          canvas,
          p.label,
          Offset(leftPad + i * slotW + slotW / 2, size.height - 16),
          const TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w600,
            color: AdminPalette.sidebarMuted,
          ),
        );
      }
    }
  }

  void _paintCenteredText(
      Canvas canvas, String text, Offset centerTop, TextStyle style) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(centerTop.dx - tp.width / 2, centerTop.dy));
  }

  @override
  bool shouldRepaint(covariant _GmvBarChartPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.gridColor != gridColor;
}

class _DonutSlice {
  final String label;
  final int count;
  final Color color;
  final int segmentIndex;

  const _DonutSlice({
    required this.label,
    required this.count,
    required this.color,
    required this.segmentIndex,
  });
}

class _JobsByStatusDonutCard extends StatelessWidget {
  final int openCount;
  final int activeCount;
  final int completedCount;
  final int cancelledCount;
  final bool jobsOk;
  final VoidCallback onAllJobsTap;
  final ValueChanged<int> onSelectSegment;

  const _JobsByStatusDonutCard({
    required this.openCount,
    required this.activeCount,
    required this.completedCount,
    required this.cancelledCount,
    required this.jobsOk,
    required this.onAllJobsTap,
    required this.onSelectSegment,
  });

  @override
  Widget build(BuildContext context) {
    final slices = [
      _DonutSlice(
        label: 'Open',
        count: openCount,
        color: AdminPalette.orange,
        segmentIndex: 0,
      ),
      _DonutSlice(
        label: 'Completed',
        count: completedCount,
        color: AdminPalette.emerald,
        segmentIndex: 2,
      ),
      _DonutSlice(
        label: 'Active / Assigned',
        count: activeCount,
        color: AdminPalette.sky,
        segmentIndex: 1,
      ),
      _DonutSlice(
        label: 'Cancelled',
        count: cancelledCount,
        color: AdminPalette.rose,
        segmentIndex: 3,
      ),
    ];
    final total = slices.fold<int>(0, (sum, s) => sum + s.count);

    return AdminCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Jobs by Status',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onAllJobsTap,
                child: const Text('All jobs →'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              SizedBox(
                width: 136,
                height: 136,
                child: CustomPaint(
                  size: const Size(136, 136),
                  painter: _DonutRingPainter(slices: slices, total: total),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  children: [
                    for (final s in slices)
                      InkWell(
                        onTap: () => onSelectSegment(s.segmentIndex),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 7, horizontal: 6),
                          child: Row(
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: s.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  s.label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                              ),
                              Text(
                                jobsOk ? '${s.count}' : 'Err',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: AdminPalette.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutRingPainter extends CustomPainter {
  final List<_DonutSlice> slices;
  final int total;

  const _DonutRingPainter({required this.slices, required this.total});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromCircle(
      center: Offset(size.width / 2, size.height / 2),
      radius: size.width / 2 - 12,
    );
    const stroke = 20.0;

    if (total <= 0) {
      canvas.drawArc(
        rect,
        0,
        math.pi * 2,
        false,
        Paint()
          ..color = AdminPalette.subtleSurface
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      return;
    }

    double startAngle = -math.pi / 2;
    for (final s in slices) {
      if (s.count <= 0) continue;
      final sweep = (s.count / total) * math.pi * 2;
      canvas.drawArc(
        rect,
        startAngle,
        sweep,
        false,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutRingPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.slices != slices;
}

class _TradeBarData {
  final String label;
  final int count;

  const _TradeBarData({required this.label, required this.count});
}

class _JobsByTradeCard extends StatelessWidget {
  final List<_TradeBarData> bars;
  final bool jobsOk;
  final VoidCallback onZonesTradesTap;

  const _JobsByTradeCard({
    required this.bars,
    required this.jobsOk,
    required this.onZonesTradesTap,
  });

  @override
  Widget build(BuildContext context) {
    final maxCount = bars.isEmpty
        ? 1
        : math.max(1, bars.map((b) => b.count).reduce(math.max));

    return AdminCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Jobs by Trade',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AdminPalette.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onZonesTradesTap,
                child: const Text('Zones & Trades →'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final b in bars.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      b.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AdminPalette.mutedInk,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) => Stack(
                        children: [
                          Container(
                            height: 14,
                            width: c.maxWidth,
                            decoration: BoxDecoration(
                              color: AdminPalette.obsidian,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: AdminPalette.hairline, width: 0.7),
                            ),
                          ),
                          Container(
                            height: 14,
                            width: jobsOk && b.count > 0
                                ? math.max(12.0, c.maxWidth * (b.count / maxCount))
                                : 0,
                            decoration: BoxDecoration(
                              color: AdminPalette.isDark
                                  ? AdminPalette.subtleSurface
                                  : AdminPalette.sidebarBg,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                  color: AdminPalette.isDark
                                      ? AdminPalette.hairlineStrong
                                      : AdminPalette.sidebarBg,
                                  width: 0.7),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 28,
                    child: Text(
                      jobsOk ? '${b.count}' : 'Err',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AdminPalette.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _TableHeaderCell extends StatelessWidget {
  final String text;

  const _TableHeaderCell(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          color: AdminPalette.sidebarMuted,
        ),
      ),
    );
  }
}

// =============================================================================
// CONTROLS TAB
// =============================================================================

class AdminControlsTab extends StatefulWidget {
  final VoidCallback onSignedOut;

  const AdminControlsTab({super.key, required this.onSignedOut});

  @override
  State<AdminControlsTab> createState() => _AdminControlsTabState();
}

class _AdminControlsTabState extends State<AdminControlsTab> {
  late TextEditingController _weeklyCtrl;
  late TextEditingController _monthlyCtrl;
  late TextEditingController _trialCtrl;
  late TextEditingController _turnCtrl;
  late TextEditingController _nayapayCtrl;
  late TextEditingController _whatsappCtrl;
  late TextEditingController _bannerCtrl;
  DateTime? _syncedFromAt;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _weeklyCtrl = TextEditingController();
    _monthlyCtrl = TextEditingController();
    _trialCtrl = TextEditingController();
    _turnCtrl = TextEditingController();
    _nayapayCtrl = TextEditingController();
    _whatsappCtrl = TextEditingController();
    _bannerCtrl = TextEditingController();
    _syncControllersFromService(force: true);
    AdminSupabaseService.instance.addListener(_onSvcChanged);
  }

  void _onSvcChanged() {
    _syncControllersFromService();
  }

  void _syncControllersFromService({bool force = false}) {
    final svc = AdminSupabaseService.instance;
    if (!force && _syncedFromAt == svc.lastSyncAt) return;
    _syncedFromAt = svc.lastSyncAt;
    final s = svc.platformSettings;
    _weeklyCtrl.text = s.weeklyPassPricePkr.toString();
    _monthlyCtrl.text = s.monthlyPassPricePkr.toString();
    _trialCtrl.text = s.trialPassDays.toString();
    _turnCtrl.text = s.dispatchTurnSeconds.toString();
    _nayapayCtrl.text = s.nayapayNumber;
    _whatsappCtrl.text = s.supportWhatsapp;
    _bannerCtrl.text = s.pilotBannerText;
  }

  @override
  void dispose() {
    AdminSupabaseService.instance.removeListener(_onSvcChanged);
    _weeklyCtrl.dispose();
    _monthlyCtrl.dispose();
    _trialCtrl.dispose();
    _turnCtrl.dispose();
    _nayapayCtrl.dispose();
    _whatsappCtrl.dispose();
    _bannerCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings(
    String confirmSummary,
    AdminPlatformSettings next,
  ) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: 'Confirm Platform Controls Update',
      message: confirmSummary,
      confirmLabel: 'Save Controls',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _saving = true);
    final res = await AdminSupabaseService.instance.updatePlatformSettings(next);
    if (!mounted) return;
    setState(() => _saving = false);
    showAdminFeedback(context, res);
  }

  Future<void> _openAddZoneDialog() async {
    final idCtrl = TextEditingController();
    final nameEnCtrl = TextEditingController();
    final nameUrCtrl = TextEditingController();
    final zoneCtrl = TextEditingController();
    final latCtrl = TextEditingController(text: '24.8607');
    final lngCtrl = TextEditingController(text: '67.0011');
    final surgeCtrl = TextEditingController(text: '1.0');

    final created = await showDialog<AdminZone>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminPalette.card,
        title: const Text('Add City or Pilot Sector',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: idCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Zone ID (e.g. clifton-2)')),
              const SizedBox(height: 8),
              TextField(
                  controller: nameEnCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Sector Name (English)')),
              const SizedBox(height: 8),
              TextField(
                  controller: nameUrCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Sector Name (Urdu)')),
              const SizedBox(height: 8),
              TextField(
                  controller: zoneCtrl,
                  decoration:
                      const InputDecoration(labelText: 'City / Area Group')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                      child: TextField(
                          controller: latCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Latitude'))),
                  const SizedBox(width: 8),
                  Expanded(
                      child: TextField(
                          controller: lngCtrl,
                          keyboardType: TextInputType.number,
                          decoration:
                              const InputDecoration(labelText: 'Longitude'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: surgeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Surge Multiplier (1.0)')),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final slug = idCtrl.text.trim().toLowerCase().replaceAll(' ', '-');
              if (slug.isEmpty || nameEnCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(AdminZone(
                id: slug,
                nameEn: nameEnCtrl.text.trim(),
                nameUr: nameUrCtrl.text.trim().isEmpty
                    ? nameEnCtrl.text.trim()
                    : nameUrCtrl.text.trim(),
                zone: zoneCtrl.text.trim().isEmpty
                    ? 'Pakistan Expansion'
                    : zoneCtrl.text.trim(),
                lat: double.tryParse(latCtrl.text) ?? 24.8607,
                lng: double.tryParse(lngCtrl.text) ?? 67.0011,
                isActive: true,
                surgeMultiplier: double.tryParse(surgeCtrl.text) ?? 1.0,
              ));
            },
            child: const Text('Save Zone'),
          ),
        ],
      ),
    );
    if (created != null && mounted) {
      final res = await AdminSupabaseService.instance.upsertZone(created);
      if (mounted) showAdminFeedback(context, res);
    }
  }

  Widget _responsivePair(bool narrow, Widget left, Widget right) {
    if (narrow) {
      return Column(
        children: [
          left,
          const SizedBox(height: 10),
          right,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: left),
        const SizedBox(width: 10),
        Expanded(child: right),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final s = svc.platformSettings;
    final banners = buildSectionErrorBanners(svc, {
      'platform_settings': 'Controls',
      'neighborhood_zones': 'Zones',
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            ...banners,
            if (banners.isNotEmpty) const SizedBox(height: 10),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Global App Switches',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Control behavior across Customer App and UstadPlace Pro (`platform_settings`).',
                    style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                  ),
                  const SizedBox(height: 12),
                  AdminOnOffRow(
                    icon: Icons.bolt_outlined,
                    title: '10s Auto-Dispatch Ring',
                    subtitle:
                        'Send job alerts sequentially to nearest online Ustads',
                    value: s.autoDispatchEnabled,
                    busy: _saving,
                    onChanged: (v) => _saveSettings(
                      'Set Auto-Dispatch to ${v ? "ON" : "OFF"}?',
                      s.copyWith(autoDispatchEnabled: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AdminOnOffRow(
                    icon: Icons.badge_outlined,
                    title: 'Require CNIC KYC to Bid',
                    subtitle: 'Enforce Admin KYC verification in UstadPlace Pro',
                    value: s.requireKycForBidding,
                    busy: _saving,
                    onChanged: (v) => _saveSettings(
                      'Set Require KYC for Bidding to ${v ? "ON" : "OFF"}?',
                      s.copyWith(requireKycForBidding: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AdminOnOffRow(
                    icon: Icons.card_membership_outlined,
                    title: 'Require Active Pass to Bid',
                    subtitle: 'Enforce active Ustad Pass / trial expiry',
                    value: s.requirePassForBidding,
                    busy: _saving,
                    onChanged: (v) => _saveSettings(
                      'Set Require Pass for Bidding to ${v ? "ON" : "OFF"}?',
                      s.copyWith(requirePassForBidding: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AdminOnOffRow(
                    icon: Icons.construction_outlined,
                    title: 'Maintenance Mode',
                    subtitle: 'Pause new bookings while rolling out updates',
                    value: s.maintenanceMode,
                    busy: _saving,
                    onChanged: (v) => _saveSettings(
                      'Set Maintenance Mode to ${v ? "ON" : "OFF"}?',
                      s.copyWith(maintenanceMode: v),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pass Pricing, Support & App Banner',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _responsivePair(
                    narrow,
                    TextField(
                      controller: _weeklyCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Weekly Pass (PKR)'),
                    ),
                    TextField(
                      controller: _monthlyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Monthly Pass (PKR)'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _responsivePair(
                    narrow,
                    TextField(
                      controller: _trialCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'KYC Trial Days'),
                    ),
                    TextField(
                      controller: _turnCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Turn Timer (sec)'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _responsivePair(
                    narrow,
                    TextField(
                      controller: _nayapayCtrl,
                      decoration: const InputDecoration(
                          labelText: 'NayaPay / JazzCash No.'),
                    ),
                    TextField(
                      controller: _whatsappCtrl,
                      decoration:
                          const InputDecoration(labelText: 'Support WhatsApp'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _bannerCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                        labelText: 'Pilot Launch Banner Text'),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saving
                          ? null
                          : () {
                              _saveSettings(
                                'Save updated pass pricing, trial days, support numbers, and banner text?',
                                s.copyWith(
                                  weeklyPassPricePkr:
                                      int.tryParse(_weeklyCtrl.text) ??
                                          s.weeklyPassPricePkr,
                                  monthlyPassPricePkr:
                                      int.tryParse(_monthlyCtrl.text) ??
                                          s.monthlyPassPricePkr,
                                  trialPassDays: int.tryParse(_trialCtrl.text) ??
                                      s.trialPassDays,
                                  dispatchTurnSeconds:
                                      int.tryParse(_turnCtrl.text) ??
                                          s.dispatchTurnSeconds,
                                  nayapayNumber: _nayapayCtrl.text.trim(),
                                  supportWhatsapp: _whatsappCtrl.text.trim(),
                                  pilotBannerText: _bannerCtrl.text.trim(),
                                ),
                              );
                            },
                      child: const Text('Save Pricing & Banner Controls'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilot Zones & City Expansion',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AdminPalette.ink,
                              ),
                            ),
                            Text(
                              'Launch small sectors first, expand across Pakistan anytime.',
                              style: TextStyle(
                                  fontSize: 11, color: AdminPalette.mutedInk),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _openAddZoneDialog,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Zone'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  for (final z in svc.zones) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AdminPalette.obsidian,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminPalette.hairline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  z.nameEn,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AdminPalette.ink,
                                  ),
                                ),
                                Text(
                                  '${z.zone} • ${z.surgeMultiplier.toStringAsFixed(2)}x surge',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: AdminPalette.mutedInk),
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<double>(
                            tooltip: 'Surge Multiplier',
                            onSelected: (mult) async {
                              final res = await svc
                                  .upsertZone(z.copyWith(surgeMultiplier: mult));
                              if (context.mounted) {
                                showAdminFeedback(context, res);
                              }
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                  value: 1.0, child: Text('1.00x (Normal)')),
                              PopupMenuItem(
                                  value: 1.15, child: Text('1.15x (Busy)')),
                              PopupMenuItem(
                                  value: 1.30, child: Text('1.30x (Peak)')),
                            ],
                            child: AdminStatusPill.sky(
                                '${z.surgeMultiplier.toStringAsFixed(2)}x'),
                          ),
                          const SizedBox(width: 8),
                          InkWell(
                            onTap: () async {
                              final res = await svc
                                  .upsertZone(z.copyWith(isActive: !z.isActive));
                              if (context.mounted) {
                                showAdminFeedback(context, res);
                              }
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: z.isActive
                                ? AdminStatusPill.emerald('Active')
                                : AdminStatusPill.neutral('Paused'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            AdminCard(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Signed-in Admin',
                            style: TextStyle(
                                fontSize: 12, color: AdminPalette.mutedInk)),
                        const SizedBox(height: 2),
                        Text(svc.adminEmail,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AdminPalette.ink,
                            )),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await svc.signOut();
                      widget.onSignedOut();
                    },
                    icon: const Icon(Icons.logout, size: 16),
                    label: const Text('Sign Out'),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ChecklistRowData {
  final int step;
  final String title;
  final String badge;
  final bool done;
  final bool failed;
  final String actionLabel;
  final VoidCallback onTap;

  const _ChecklistRowData({
    required this.step,
    required this.title,
    required this.badge,
    required this.done,
    this.failed = false,
    required this.actionLabel,
    required this.onTap,
  });
}

class _ChecklistTile extends StatelessWidget {
  final _ChecklistRowData item;

  const _ChecklistTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AdminPalette.obsidian,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AdminPalette.hairline),
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: item.failed
                  ? AdminPalette.roseSoft
                  : (item.done
                      ? AdminPalette.emeraldSoft
                      : AdminPalette.subtleSurface),
              border: Border.all(
                color: item.failed
                    ? AdminPalette.rose
                    : (item.done
                        ? AdminPalette.emerald
                        : AdminPalette.hairlineStrong),
              ),
            ),
            child: Center(
              child: item.failed
                  ? const Icon(Icons.error_outline,
                      size: 14, color: AdminPalette.rose)
                  : (item.done
                      ? const Icon(Icons.check,
                          size: 14, color: AdminPalette.emerald)
                      : Text(
                          '${item.step}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: AdminPalette.mutedInk,
                          ),
                        )),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                  ),
                ),
                const SizedBox(height: 3),
                item.failed
                    ? AdminStatusPill.rose(item.badge)
                    : (item.done
                        ? AdminStatusPill.emerald(item.badge)
                        : AdminStatusPill.amber(item.badge)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          item.done
              ? OutlinedButton(
                  onPressed: item.onTap,
                  child: Text(item.actionLabel),
                )
              : ElevatedButton(
                  onPressed: item.onTap,
                  style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 36)),
                  child: Text(item.actionLabel),
                ),
        ],
      ),
    );
  }
}
