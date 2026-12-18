import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';

class AdminOverviewTab extends StatefulWidget {
  final ValueChanged<int> onJumpToTechnicians;
  final ValueChanged<int> onJumpToCustomers;
  final ValueChanged<int> onJumpToJobs;
  final ValueChanged<int> onJumpToPasses;
  final ValueChanged<int> onJumpToReviewsSos;
  final VoidCallback onJumpToControls;

  const AdminOverviewTab({
    super.key,
    required this.onJumpToTechnicians,
    required this.onJumpToCustomers,
    required this.onJumpToJobs,
    required this.onJumpToPasses,
    required this.onJumpToReviewsSos,
    required this.onJumpToControls,
  });

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  bool _savingSwitch = false;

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

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final hasSynced = svc.lastSyncAt != null || svc.isDemoMode;

    bool tableOk(String key) =>
        hasSynced && !svc.sectionErrors.containsKey(key);

    final workersOk = tableOk('worker_profiles');
    final jobsOk = tableOk('job_requests');
    final passesOk = tableOk('pass_transactions');
    final ticketsOk = tableOk('support_tickets');
    final settingsOk = tableOk('platform_settings');
    final zonesOk = tableOk('neighborhood_zones');

    final verifiedWorkers =
        svc.workers.where((w) => w.kycStatus == 'verified').length;
    final onlineWorkers =
        svc.workers.where((w) => w.isOnline && !w.isSuspended).length;
    final pendingKyc =
        svc.workers.where((w) => w.kycStatus == 'pending').length;
    final expiredPassWorkers =
        svc.workers.where((w) => w.isPassExpired).length;
    final pendingPasses =
        svc.passTransactions.where((p) => p.status == 'pending').length;
    final openTickets =
        svc.supportTickets.where((t) => t.status != 'resolved').length;
    final activeJobs = svc.jobs.where((j) => j.isActive).length;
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
        onTap: widget.onJumpToControls,
      ),
    ];

    final doneCount = checklistItems.where((c) => c.done).length;
    final settings = svc.platformSettings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...sectionBanners,
        if (sectionBanners.isNotEmpty) const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossCount = constraints.maxWidth > 780 ? 4 : 2;
            return GridView.count(
              crossAxisCount: crossCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: constraints.maxWidth > 780 ? 1.85 : 1.65,
              children: [
                _KpiTile(
                  label: 'Verified Ustads',
                  value: workersOk
                      ? '$verifiedWorkers / ${svc.workers.length}'
                      : 'Error',
                  accent: workersOk ? AdminPalette.emerald : AdminPalette.rose,
                  onTap: () => widget.onJumpToTechnicians(2),
                ),
                _KpiTile(
                  label: 'Online Now',
                  value: workersOk ? '$onlineWorkers' : 'Error',
                  accent: workersOk ? AdminPalette.sky : AdminPalette.rose,
                  onTap: () => widget.onJumpToTechnicians(0),
                ),
                _KpiTile(
                  label: 'Active Jobs',
                  value: jobsOk ? '$activeJobs' : 'Error',
                  accent: jobsOk ? AdminPalette.ink : AdminPalette.rose,
                  onTap: () => widget.onJumpToJobs(1),
                ),
                _KpiTile(
                  label: 'Completed GMV',
                  value: jobsOk ? formatPkr(completedGmv) : 'Error',
                  accent: jobsOk ? AdminPalette.emerald : AdminPalette.rose,
                  onTap: () => widget.onJumpToJobs(2),
                ),
                _KpiTile(
                  label: 'Pending KYC',
                  value: workersOk ? '$pendingKyc' : 'Error',
                  accent: !workersOk
                      ? AdminPalette.rose
                      : (pendingKyc > 0
                          ? AdminPalette.amber
                          : AdminPalette.emerald),
                  onTap: () => widget.onJumpToTechnicians(1),
                ),
                _KpiTile(
                  label: 'Pending Pass Requests',
                  value: passesOk ? '$pendingPasses' : 'Error',
                  accent: !passesOk
                      ? AdminPalette.rose
                      : (pendingPasses > 0
                          ? AdminPalette.amber
                          : AdminPalette.emerald),
                  onTap: () => widget.onJumpToPasses(0),
                ),
                _KpiTile(
                  label: 'Expired Passes',
                  value: workersOk ? '$expiredPassWorkers' : 'Error',
                  accent: !workersOk || expiredPassWorkers > 0
                      ? AdminPalette.rose
                      : AdminPalette.emerald,
                  onTap: () => widget.onJumpToTechnicians(4),
                ),
                _KpiTile(
                  label: 'Open SOS',
                  value: ticketsOk ? '$openTickets' : 'Error',
                  accent: !ticketsOk || openTickets > 0
                      ? AdminPalette.rose
                      : AdminPalette.emerald,
                  onTap: () => widget.onJumpToReviewsSos(1),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Operations checklist',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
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
                                    : AdminPalette.hairline),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      const SizedBox(width: 4),
                      Text(
                        '$doneCount/${checklistItems.length}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < checklistItems.length; i++) ...[
                _ChecklistTile(item: checklistItems[i]),
                if (i < checklistItems.length - 1) const SizedBox(height: 8),
              ],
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
                  const Text(
                    'Automation',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  TextButton(
                    onPressed: widget.onJumpToControls,
                    child: const Text('All Controls'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              AdminOnOffRow(
                icon: Icons.bolt_outlined,
                title:
                    'Auto-dispatch every ${settings.dispatchTurnSeconds}s across nearest Ustads',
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
        ),
        const SizedBox(height: 14),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Live Fleet Radar',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  AdminStatusPill.emerald('${svc.workers.length} Techs'),
                ],
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  height: 210,
                  child: FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(
                        svc.zones.isNotEmpty
                            ? svc.zones.first.lat
                            : AdminConfig.defaultCenterLat,
                        svc.zones.isNotEmpty
                            ? svc.zones.first.lng
                            : AdminConfig.defaultCenterLng,
                      ),
                      initialZoom: 13.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate:
                            'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: AdminConfig.bundleId,
                      ),
                      MarkerLayer(
                        markers: [
                          for (final w in svc.workers)
                            Marker(
                              point: LatLng(w.lat, w.lng),
                              width: 110,
                              height: 36,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: w.isSuspended
                                      ? AdminPalette.rose
                                      : (w.isOnline
                                          ? AdminPalette.emerald
                                          : AdminPalette.ink),
                                  borderRadius: BorderRadius.circular(999),
                                  border:
                                      Border.all(color: Colors.white, width: 1.5),
                                ),
                                child: Center(
                                  child: Text(
                                    w.fullName.split(' ').first,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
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
              const Text(
                'Recent Admin Audit Log',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 10),
              if (svc.auditLogs.isEmpty)
                const Text(
                  'No admin actions logged yet.',
                  style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                )
              else
                for (final log in svc.auditLogs.take(10))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AdminPalette.canvas,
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
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'By ${log.actorName}',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      color: AdminPalette.mutedInk),
                                ),
                                if (log.detail.isNotEmpty)
                                  Text(
                                    log.detail,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AdminPalette.mutedInk),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatShortDate(log.createdAt),
                            style: const TextStyle(
                                fontSize: 10, color: AdminPalette.mutedInk),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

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
  final _bcTitleCtrl = TextEditingController();
  final _bcBodyCtrl = TextEditingController();
  String _bcAudience = 'all_workers';
  String? _bcZoneId;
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
    if (_bcZoneId == null && svc.zones.isNotEmpty) {
      _bcZoneId = svc.zones.first.id;
    }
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
    _bcTitleCtrl.dispose();
    _bcBodyCtrl.dispose();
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
                  decoration:
                      const InputDecoration(labelText: 'Zone ID (e.g. clifton-2)')),
              const SizedBox(height: 8),
              TextField(
                  controller: nameEnCtrl,
                  decoration:
                      const InputDecoration(labelText: 'Sector Name (English)')),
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
                          decoration: const InputDecoration(labelText: 'Latitude'))),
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
                  decoration:
                      const InputDecoration(labelText: 'Surge Multiplier (1.0)')),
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
      'broadcasts': 'Broadcasts',
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        final narrow = constraints.maxWidth < 520;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ...banners,
            if (banners.isNotEmpty) const SizedBox(height: 10),
            AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Global App Switches',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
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
                    title: 'Require Active Zero-Cut Pass to Bid',
                    subtitle:
                        'Enforce Weekly/Monthly Pass or free trial balance',
                    value: s.requirePassForBidding,
                    busy: _saving,
                    onChanged: (v) => _saveSettings(
                      'Set Require Active Pass for Bidding to ${v ? "ON" : "OFF"}?',
                      s.copyWith(requirePassForBidding: v),
                    ),
                  ),
                  const SizedBox(height: 8),
                  AdminOnOffRow(
                    icon: Icons.construction_outlined,
                    title: 'Maintenance Mode',
                    subtitle:
                        'Display maintenance notice to new customer requests',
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
                  const Text(
                    'Pass Pricing, Trial & Support',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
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
                      decoration:
                          const InputDecoration(labelText: 'Monthly Pass (PKR)'),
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
                  const Text(
                    'Broadcasts (`broadcasts`)',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: _bcAudience,
                    decoration: const InputDecoration(labelText: 'Audience'),
                    items: const [
                      DropdownMenuItem(
                          value: 'all_workers',
                          child: Text('All Technicians (Ustads)')),
                      DropdownMenuItem(
                          value: 'online_workers',
                          child: Text('Online Technicians Only')),
                      DropdownMenuItem(
                          value: 'all_customers',
                          child: Text('All Customers')),
                      DropdownMenuItem(
                          value: 'zone', child: Text('Specific Pilot Zone')),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _bcAudience = v);
                    },
                  ),
                  if (_bcAudience == 'zone' && svc.zones.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: svc.zones.any((z) => z.id == _bcZoneId)
                          ? _bcZoneId
                          : svc.zones.first.id,
                      decoration: const InputDecoration(labelText: 'Zone'),
                      items: [
                        for (final z in svc.zones)
                          DropdownMenuItem(value: z.id, child: Text(z.nameEn)),
                      ],
                      onChanged: (v) => setState(() => _bcZoneId = v),
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bcTitleCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Broadcast Title'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _bcBodyCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Message Body'),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _saving
                          ? null
                          : () async {
                              if (_bcTitleCtrl.text.trim().isEmpty ||
                                  _bcBodyCtrl.text.trim().isEmpty) {
                                showAdminFeedback(
                                  context,
                                  const AdminActionResult(
                                    ok: false,
                                    error: 'Title and message body are required.',
                                  ),
                                );
                                return;
                              }
                              final confirm = await showAdminConfirmDialog(
                                context: context,
                                title: 'Send Broadcast',
                                message:
                                    'Publish "${_bcTitleCtrl.text.trim()}" to $_bcAudience?',
                                confirmLabel: 'Publish',
                              );
                              if (confirm?.confirmed != true || !mounted) return;
                              setState(() => _saving = true);
                              final res = await svc.sendBroadcast(
                                title: _bcTitleCtrl.text.trim(),
                                body: _bcBodyCtrl.text.trim(),
                                audience: _bcAudience,
                                zoneId: _bcZoneId,
                              );
                              if (!mounted) return;
                              setState(() => _saving = false);
                              if (res.ok) {
                                _bcTitleCtrl.clear();
                                _bcBodyCtrl.clear();
                              }
                              showAdminFeedback(context, res);
                            },
                      icon: const Icon(Icons.campaign_outlined, size: 17),
                      label: const Text('Send Broadcast'),
                    ),
                  ),
                  if (svc.broadcasts.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    for (final b in svc.broadcasts.take(5))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AdminPalette.canvas,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AdminPalette.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${b.title} • ${b.audience}',
                                style: const TextStyle(
                                    fontSize: 12, fontWeight: FontWeight.w700),
                              ),
                              Text(
                                b.body,
                                style: const TextStyle(
                                    fontSize: 11, color: AdminPalette.mutedInk),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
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
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pilot Zones & City Expansion',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.w800),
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
                        color: AdminPalette.canvas,
                        borderRadius: BorderRadius.circular(14),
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
                                  style: const TextStyle(
                                      fontSize: 13, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  '${z.zone} • ${z.surgeMultiplier.toStringAsFixed(2)}x surge',
                                  style: const TextStyle(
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
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: z.isActive
                                    ? AdminPalette.emeraldSoft
                                    : AdminPalette.subtleSurface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: z.isActive
                                      ? AdminPalette.emeraldBorder
                                      : AdminPalette.hairline,
                                ),
                              ),
                              child: Text(
                                z.isActive ? 'Active' : 'Paused',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: z.isActive
                                      ? AdminPalette.emerald
                                      : AdminPalette.mutedInk,
                                ),
                              ),
                            ),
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
                        const Text('Signed-in Admin',
                            style: TextStyle(
                                fontSize: 12, color: AdminPalette.mutedInk)),
                        const SizedBox(height: 2),
                        Text(svc.adminEmail,
                            style: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700)),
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

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final VoidCallback onTap;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AdminCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: AdminPalette.mutedInk,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward_ios,
                    size: 11, color: AdminPalette.mutedInk),
              ],
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: accent,
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),
      ),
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
        color: AdminPalette.canvas,
        borderRadius: BorderRadius.circular(14),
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
                      ? AdminPalette.emerald
                      : AdminPalette.subtleSurface),
              border: item.done ? null : Border.all(color: AdminPalette.hairline),
            ),
            child: Center(
              child: item.failed
                  ? const Icon(Icons.error_outline,
                      size: 15, color: AdminPalette.rose)
                  : (item.done
                      ? const Icon(Icons.check, size: 15, color: Colors.white)
                      : Text(
                          '${item.step}',
                          style: const TextStyle(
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
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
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
