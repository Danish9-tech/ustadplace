import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';

class AdminOverviewTab extends StatefulWidget {
  final VoidCallback onJumpToKyc;
  final VoidCallback onJumpToPasses;
  final VoidCallback onJumpToTickets;
  final VoidCallback onJumpToZones;
  final VoidCallback onJumpToControls;

  const AdminOverviewTab({
    super.key,
    required this.onJumpToKyc,
    required this.onJumpToPasses,
    required this.onJumpToTickets,
    required this.onJumpToZones,
    required this.onJumpToControls,
  });

  @override
  State<AdminOverviewTab> createState() => _AdminOverviewTabState();
}

class _AdminOverviewTabState extends State<AdminOverviewTab> {
  bool _savingSwitch = false;

  Future<void> _toggleSetting(AdminPlatformSettings next) async {
    setState(() => _savingSwitch = true);
    final res = await AdminSupabaseService.instance.updatePlatformSettings(next);
    if (!mounted) return;
    setState(() => _savingSwitch = false);
    showAdminFeedback(context, res);
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final verifiedWorkers = svc.workers.where((w) => w.kycStatus == 'verified').length;
    final onlineWorkers = svc.workers.where((w) => w.isOnline && !w.isSuspended).length;
    final pendingKyc = svc.workers.where((w) => w.kycStatus == 'pending').length;
    final pendingPasses = svc.passTransactions.where((p) => p.status == 'pending').length;
    final openTickets = svc.supportTickets.where((t) => t.status != 'resolved').length;
    final openJobs = svc.jobs.where((j) => j.status == 'open' || j.status == 'assigned' || j.status == 'in_progress').length;
    final completedGmv = svc.jobs
        .where((j) => j.status == 'completed')
        .fold<int>(0, (sum, j) => sum + (j.finalPricePkr ?? j.offerPricePkr));
    final activeZonesCount = svc.zones.where((z) => z.isActive).length;

    // Per-section error banners — one banner per failed section
    final overviewSections = {
      'worker_profiles': 'Technicians',
      'job_requests': 'Jobs',
      'job_bids': 'Bids',
      'profiles': 'Customers',
      'pass_transactions': 'Passes',
      'support_tickets': 'SOS Tickets',
      'reviews': 'Reviews',
      'neighborhood_zones': 'Zones',
      'platform_settings': 'Controls',
      'admin_audit_logs': 'Audit Log',
    };
    final sectionBanners = svc.sectionErrors.entries
        .where((e) => overviewSections.containsKey(e.key))
        .map((e) => Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AdminPalette.roseSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AdminPalette.rose),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: AdminPalette.rose, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '${overviewSections[e.key]} failed: ${e.value}',
                      style: const TextStyle(fontSize: 12, color: AdminPalette.rose, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: svc.isLoading ? null : () => svc.refreshSnapshot(),
                    child: svc.isLoading
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('Retry', style: TextStyle(color: AdminPalette.rose, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ));

    final checklistItems = [
      _ChecklistRowData(
        step: 1,
        title: 'CNIC KYC Queue Clear',
        badge: pendingKyc == 0 ? 'Done' : 'Waiting • $pendingKyc pending',
        done: pendingKyc == 0,
        actionLabel: pendingKyc == 0 ? 'View' : 'Review KYC',
        onTap: widget.onJumpToKyc,
      ),
      _ChecklistRowData(
        step: 2,
        title: 'Zero-Cut Pass Receipts Verified',
        badge: pendingPasses == 0 ? 'Done' : 'Waiting • $pendingPasses pending',
        done: pendingPasses == 0,
        actionLabel: pendingPasses == 0 ? 'View' : 'Verify Passes',
        onTap: widget.onJumpToPasses,
      ),
      _ChecklistRowData(
        step: 3,
        title: 'Online Technicians Active',
        badge: onlineWorkers > 0 ? 'Done • $onlineWorkers online' : 'Offline • 0 active',
        done: onlineWorkers > 0,
        actionLabel: 'Fleet',
        onTap: widget.onJumpToKyc,
      ),
      _ChecklistRowData(
        step: 4,
        title: 'Support & SOS Inbox Resolved',
        badge: openTickets == 0 ? 'Done' : 'Action needed • $openTickets open',
        done: openTickets == 0,
        actionLabel: openTickets == 0 ? 'Open' : 'Resolve SOS',
        onTap: widget.onJumpToTickets,
      ),
      _ChecklistRowData(
        step: 5,
        title: '10s Auto-Dispatch Enabled',
        badge: svc.platformSettings.autoDispatchEnabled ? 'On • ${svc.platformSettings.dispatchTurnSeconds}s' : 'Paused',
        done: svc.platformSettings.autoDispatchEnabled,
        actionLabel: 'Controls',
        onTap: widget.onJumpToControls,
      ),
      _ChecklistRowData(
        step: 6,
        title: 'Active Pilot Sectors Configured',
        badge: activeZonesCount > 0 ? 'Active • $activeZonesCount zones' : 'No active zones',
        done: activeZonesCount > 0,
        actionLabel: 'Zones',
        onTap: widget.onJumpToZones,
      ),
    ];

    final doneCount = checklistItems.where((c) => c.done).length;
    final settings = svc.platformSettings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...sectionBanners,
        LayoutBuilder(
          builder: (context, constraints) {
            final crossCount = constraints.maxWidth > 780 ? 4 : 2;
            return GridView.count(
              crossAxisCount: crossCount,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: constraints.maxWidth > 780 ? 1.85 : 1.75,
              children: [
                _KpiTile(label: 'Verified Ustads', value: '$verifiedWorkers / ${svc.workers.length}', accent: AdminPalette.emerald),
                _KpiTile(label: 'Online Right Now', value: '$onlineWorkers', accent: AdminPalette.sky),
                _KpiTile(label: 'Active Jobs', value: '$openJobs', accent: AdminPalette.ink),
                _KpiTile(label: 'Completed GMV', value: formatPkr(completedGmv), accent: AdminPalette.emerald),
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
                            color: item.done ? AdminPalette.emerald : AdminPalette.hairline,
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
                title: 'Auto-dispatch every ${settings.dispatchTurnSeconds}s across nearest Ustads',
                subtitle: 'Controls UstadPlace Pro ring priority queue',
                value: settings.autoDispatchEnabled,
                busy: _savingSwitch,
                onChanged: (v) => _toggleSetting(settings.copyWith(autoDispatchEnabled: v)),
              ),
              const SizedBox(height: 8),
              AdminOnOffRow(
                icon: Icons.verified_user_outlined,
                title: 'Require verified CNIC KYC before bidding',
                subtitle: 'Only approved technicians can submit bids',
                value: settings.requireKycForBidding,
                busy: _savingSwitch,
                onChanged: (v) => _toggleSetting(settings.copyWith(requireKycForBidding: v)),
              ),
              const SizedBox(height: 8),
              AdminOnOffRow(
                icon: Icons.card_membership_outlined,
                title: 'Require active Zero-Commission Pass to bid',
                subtitle: 'Weekly ${formatPkr(settings.weeklyPassPricePkr)} / Monthly ${formatPkr(settings.monthlyPassPricePkr)}',
                value: settings.requirePassForBidding,
                busy: _savingSwitch,
                onChanged: (v) => _toggleSetting(settings.copyWith(requirePassForBidding: v)),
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
                        svc.zones.isNotEmpty ? svc.zones.first.lat : AdminConfig.defaultCenterLat,
                        svc.zones.isNotEmpty ? svc.zones.first.lng : AdminConfig.defaultCenterLng,
                      ),
                      initialZoom: 13.0,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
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
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: w.isSuspended
                                      ? AdminPalette.rose
                                      : (w.isOnline ? AdminPalette.emerald : AdminPalette.ink),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.white, width: 1.5),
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
                for (final log in svc.auditLogs.take(8))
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
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${log.action} • ${log.targetLabel}',
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                                ),
                                if (log.detail.isNotEmpty)
                                  Text(
                                    log.detail,
                                    style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                                  ),
                              ],
                            ),
                          ),
                          Text(
                            '${log.createdAt.hour.toString().padLeft(2, '0')}:${log.createdAt.minute.toString().padLeft(2, '0')}',
                            style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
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
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final s = AdminSupabaseService.instance.platformSettings;
    _weeklyCtrl = TextEditingController(text: s.weeklyPassPricePkr.toString());
    _monthlyCtrl = TextEditingController(text: s.monthlyPassPricePkr.toString());
    _trialCtrl = TextEditingController(text: s.trialPassDays.toString());
    _turnCtrl = TextEditingController(text: s.dispatchTurnSeconds.toString());
    _nayapayCtrl = TextEditingController(text: s.nayapayNumber);
    _whatsappCtrl = TextEditingController(text: s.supportWhatsapp);
    _bannerCtrl = TextEditingController(text: s.pilotBannerText);
  }

  @override
  void dispose() {
    _weeklyCtrl.dispose();
    _monthlyCtrl.dispose();
    _trialCtrl.dispose();
    _turnCtrl.dispose();
    _nayapayCtrl.dispose();
    _whatsappCtrl.dispose();
    _bannerCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveSettings(AdminPlatformSettings next) async {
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
        title: const Text('Add City or Pilot Sector', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: idCtrl, decoration: const InputDecoration(labelText: 'Zone ID (e.g. clifton-2)')),
              const SizedBox(height: 8),
              TextField(controller: nameEnCtrl, decoration: const InputDecoration(labelText: 'Sector Name (English)')),
              const SizedBox(height: 8),
              TextField(controller: nameUrCtrl, decoration: const InputDecoration(labelText: 'Sector Name (Urdu)')),
              const SizedBox(height: 8),
              TextField(controller: zoneCtrl, decoration: const InputDecoration(labelText: 'City / Area Group')),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: TextField(controller: latCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Latitude'))),
                  const SizedBox(width: 8),
                  Expanded(child: TextField(controller: lngCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Longitude'))),
                ],
              ),
              const SizedBox(height: 8),
              TextField(controller: surgeCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Surge Multiplier (1.0)')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final slug = idCtrl.text.trim().toLowerCase().replaceAll(' ', '-');
              if (slug.isEmpty || nameEnCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop(AdminZone(
                id: slug,
                nameEn: nameEnCtrl.text.trim(),
                nameUr: nameUrCtrl.text.trim().isEmpty ? nameEnCtrl.text.trim() : nameUrCtrl.text.trim(),
                zone: zoneCtrl.text.trim().isEmpty ? 'Pakistan Expansion' : zoneCtrl.text.trim(),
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

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final s = svc.platformSettings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                'Control behavior across Customer App and UstadPlace Pro immediately.',
                style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
              ),
              const SizedBox(height: 12),
              AdminOnOffRow(
                icon: Icons.bolt_outlined,
                title: '10s Auto-Dispatch Ring',
                subtitle: 'Send job alerts sequentially to nearest online Ustads',
                value: s.autoDispatchEnabled,
                busy: _saving,
                onChanged: (v) => _saveSettings(s.copyWith(autoDispatchEnabled: v)),
              ),
              const SizedBox(height: 8),
              AdminOnOffRow(
                icon: Icons.badge_outlined,
                title: 'Require CNIC KYC to Bid',
                subtitle: 'Enforce Admin KYC verification in UstadPlace Pro',
                value: s.requireKycForBidding,
                busy: _saving,
                onChanged: (v) => _saveSettings(s.copyWith(requireKycForBidding: v)),
              ),
              const SizedBox(height: 8),
              AdminOnOffRow(
                icon: Icons.card_membership_outlined,
                title: 'Require Active Zero-Cut Pass to Bid',
                subtitle: 'Enforce Weekly/Monthly Pass or free trial balance',
                value: s.requirePassForBidding,
                busy: _saving,
                onChanged: (v) => _saveSettings(s.copyWith(requirePassForBidding: v)),
              ),
              const SizedBox(height: 8),
              AdminOnOffRow(
                icon: Icons.construction_outlined,
                title: 'Maintenance Mode',
                subtitle: 'Display maintenance notice to new customer requests',
                value: s.maintenanceMode,
                busy: _saving,
                onChanged: (v) => _saveSettings(s.copyWith(maintenanceMode: v)),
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
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _weeklyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Weekly Pass (PKR)'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _monthlyCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Monthly Pass (PKR)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _trialCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'KYC Trial Days'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _turnCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Turn Timer (sec)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _nayapayCtrl,
                      decoration: const InputDecoration(labelText: 'NayaPay / JazzCash No.'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _whatsappCtrl,
                      decoration: const InputDecoration(labelText: 'Support WhatsApp'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bannerCtrl,
                decoration: const InputDecoration(labelText: 'Pilot Launch Banner Text'),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _saving
                      ? null
                      : () {
                          _saveSettings(s.copyWith(
                            weeklyPassPricePkr: int.tryParse(_weeklyCtrl.text) ?? s.weeklyPassPricePkr,
                            monthlyPassPricePkr: int.tryParse(_monthlyCtrl.text) ?? s.monthlyPassPricePkr,
                            trialPassDays: int.tryParse(_trialCtrl.text) ?? s.trialPassDays,
                            dispatchTurnSeconds: int.tryParse(_turnCtrl.text) ?? s.dispatchTurnSeconds,
                            nayapayNumber: _nayapayCtrl.text.trim(),
                            supportWhatsapp: _whatsappCtrl.text.trim(),
                            pilotBannerText: _bannerCtrl.text.trim(),
                          ));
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
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pilot Zones & City Expansion',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          'Launch small sectors first, expand across Pakistan anytime.',
                          style: TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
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
                              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${z.zone} • ${z.surgeMultiplier.toStringAsFixed(2)}x surge',
                              style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuButton<double>(
                        tooltip: 'Surge Multiplier',
                        onSelected: (mult) async {
                          final res = await svc.upsertZone(z.copyWith(surgeMultiplier: mult));
                          if (context.mounted) showAdminFeedback(context, res);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 1.0, child: Text('1.00x (Normal)')),
                          PopupMenuItem(value: 1.15, child: Text('1.15x (Busy)')),
                          PopupMenuItem(value: 1.30, child: Text('1.30x (Peak)')),
                        ],
                        child: AdminStatusPill.sky('${z.surgeMultiplier.toStringAsFixed(2)}x'),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () async {
                          final res = await svc.upsertZone(z.copyWith(isActive: !z.isActive));
                          if (context.mounted) showAdminFeedback(context, res);
                        },
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: z.isActive ? AdminPalette.emeraldSoft : AdminPalette.subtleSurface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: z.isActive ? AdminPalette.emeraldBorder : AdminPalette.hairline,
                            ),
                          ),
                          child: Text(
                            z.isActive ? 'Active' : 'Paused',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: z.isActive ? AdminPalette.emerald : AdminPalette.mutedInk,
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
                    const Text('Signed-in Admin', style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk)),
                    const SizedBox(height: 2),
                    Text(svc.adminEmail, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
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
  }
}

class _KpiTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _KpiTile({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AdminPalette.mutedInk,
            ),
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
    );
  }
}

class _ChecklistRowData {
  final int step;
  final String title;
  final String badge;
  final bool done;
  final String actionLabel;
  final VoidCallback onTap;

  const _ChecklistRowData({
    required this.step,
    required this.title,
    required this.badge,
    required this.done,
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
              color: item.done ? AdminPalette.emerald : AdminPalette.subtleSurface,
              border: item.done ? null : Border.all(color: AdminPalette.hairline),
            ),
            child: Center(
              child: item.done
                  ? const Icon(Icons.check, size: 15, color: Colors.white)
                  : Text(
                      '${item.step}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AdminPalette.mutedInk,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                item.done
                    ? AdminStatusPill.emerald(item.badge)
                    : AdminStatusPill.amber(item.badge),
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
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 36)),
                  child: Text(item.actionLabel),
                ),
        ],
      ),
    );
  }
}
