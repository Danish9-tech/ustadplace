import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';

class _TabSectionHeader extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;

  const _TabSectionHeader({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 12,
      runSpacing: 10,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow.toUpperCase(),
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
                color: AdminPalette.orange,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AdminPalette.ink,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
            ),
          ],
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

Future<void> _exportCsvToClipboardAndDownload({
  required BuildContext context,
  required String filenameLabel,
  required List<String> lines,
  required int rowCount,
}) async {
  final csv = lines.join('\n');
  await Clipboard.setData(ClipboardData(text: csv));
  final uri = Uri.dataFromString(csv, mimeType: 'text/csv', encoding: utf8);
  try {
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!context.mounted) return;
  showAdminFeedback(
    context,
    AdminActionResult(
      ok: true,
      message: 'Exported $rowCount $filenameLabel rows (CSV copied).',
    ),
  );
}

String _csvCell(String v) => '"${v.replaceAll('"', '""')}"';

// =============================================================================
// LIVE DISPATCH DESK
// =============================================================================

class AdminLiveDispatchTab extends StatefulWidget {
  final String externalSearch;

  const AdminLiveDispatchTab({super.key, this.externalSearch = ''});

  @override
  State<AdminLiveDispatchTab> createState() => _AdminLiveDispatchTabState();
}

class _AdminLiveDispatchTabState extends State<AdminLiveDispatchTab> {
  String? _selectedJobId;
  bool _busy = false;

  Future<void> _assignWorker(AdminJob job, AdminWorker worker) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: 'Manual Dispatch Assignment',
      message:
          'Assign "${job.titleEn}" (${AdminConfig.tradeLabel(job.trade)}) to ${worker.fullName}?',
      confirmLabel: 'Assign Now',
      showReasonField: true,
      requireReason: true,
      reasonLabel: 'Dispatch intervention reason',
      initialReason: 'Manual rescue from Live Dispatch Desk',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.overrideJob(
      jobId: job.id,
      action: 'reassign',
      workerId: worker.id,
      reason: confirm!.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final q = widget.externalSearch.trim().toLowerCase();
    final now = DateTime.now();
    final bidJobIds = {for (final b in svc.bids) b.jobId};

    final openJobs = svc.jobs
        .where((j) =>
            (j.status == 'open' || j.isActive) &&
            (q.isEmpty ||
                j.titleEn.toLowerCase().contains(q) ||
                j.customerName.toLowerCase().contains(q) ||
                j.trade.toLowerCase().contains(q)))
        .toList();

    final selectedJob = openJobs.isEmpty
        ? null
        : openJobs.firstWhere(
            (j) => j.id == _selectedJobId,
            orElse: () => openJobs.first,
          );

    final onlineTechs = svc.workers
        .where((w) =>
            w.kycStatus == 'verified' &&
            !w.isSuspended &&
            (q.isEmpty ||
                w.fullName.toLowerCase().contains(q) ||
                w.trade.toLowerCase().contains(q)))
        .toList()
      ..sort((a, b) {
        final aMatch = selectedJob != null && a.trade == selectedJob.trade ? 0 : 1;
        final bMatch = selectedJob != null && b.trade == selectedJob.trade ? 0 : 1;
        if (aMatch != bMatch) return aMatch.compareTo(bMatch);
        final aOn = a.isOnline ? 0 : 1;
        final bOn = b.isOnline ? 0 : 1;
        return aOn.compareTo(bOn);
      });

    final banners = buildSectionErrorBanners(svc, {
      'job_requests': 'Jobs',
      'job_bids': 'Bids',
      'worker_profiles': 'Technicians',
    });

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...banners,
        if (banners.isNotEmpty) const SizedBox(height: 12),
        _TabSectionHeader(
          eyebrow: 'OPERATIONS · REAL-TIME RING MONITOR',
          title: 'Live Dispatch Desk',
          subtitle:
              '${onlineTechs.where((w) => w.isOnline).length} Ustads online · ${openJobs.where((j) => j.status == "open" && !bidJobIds.contains(j.id) && now.difference(j.createdAt).inMinutes >= 10).length} open jobs waiting >10m without bids',
          trailing: AdminStatusPill.teal(
            'Turn timer: ${svc.platformSettings.dispatchTurnSeconds}s',
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 900;
            final leftCard = AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Open & Active Queue (${openJobs.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (openJobs.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No open or active jobs awaiting dispatch.',
                        style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                      ),
                    )
                  else
                    for (final j in openJobs) ...[
                      InkWell(
                        onTap: () => setState(() => _selectedJobId = j.id),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: selectedJob?.id == j.id
                                ? AdminPalette.orangeSoft
                                : AdminPalette.obsidian,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selectedJob?.id == j.id
                                  ? AdminPalette.orange
                                  : AdminPalette.hairline,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      j.titleEn,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AdminPalette.ink,
                                      ),
                                    ),
                                  ),
                                  if (j.status == 'open' &&
                                      !bidJobIds.contains(j.id) &&
                                      now.difference(j.createdAt).inMinutes >= 10)
                                    AdminStatusPill.rose('No bids >10m')
                                  else
                                    AdminStatusPill.orange(j.status),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${AdminConfig.tradeLabel(j.trade)} • ${j.customerName} • ${j.neighborhoodId} • ${formatPkr(j.effectivePricePkr)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
            );

            final rightCard = AdminCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    selectedJob != null
                        ? 'Matching Technicians for "${selectedJob.titleEn}"'
                        : 'Verified Technicians (${onlineTechs.length})',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AdminPalette.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (onlineTechs.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No verified non-suspended technicians available.',
                        style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                      ),
                    )
                  else
                    for (final w in onlineTechs) ...[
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
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          w.fullName,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: AdminPalette.ink,
                                          ),
                                        ),
                                      ),
                                      w.isOnline
                                          ? AdminStatusPill.emerald('Online')
                                          : AdminStatusPill.neutral('Offline'),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    '${AdminConfig.tradeLabel(w.trade)} • ${w.neighborhoodId} • ${formatPkr(w.startingRatePkr)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AdminPalette.mutedInk,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (selectedJob != null) ...[
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: _busy
                                    ? null
                                    : () => _assignWorker(selectedJob, w),
                                child: const Text('Assign'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
            );

            if (!twoCol) {
              return Column(
                children: [
                  leftCard,
                  const SizedBox(height: 14),
                  rightCard,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: leftCard),
                const SizedBox(width: 14),
                Expanded(child: rightCard),
              ],
            );
          },
        ),
      ],
    );
  }
}

// =============================================================================
// ZONES & TRADES
// =============================================================================

class AdminZonesTradesTab extends StatelessWidget {
  final VoidCallback onJumpToControls;

  const AdminZonesTradesTab({super.key, required this.onJumpToControls});

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final banners = buildSectionErrorBanners(svc, {
      'neighborhood_zones': 'Zones',
      'worker_profiles': 'Technicians',
      'job_requests': 'Jobs',
    });

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...banners,
        if (banners.isNotEmpty) const SizedBox(height: 12),
        _TabSectionHeader(
          eyebrow: 'OPERATIONS · EXPANSION & SUPPLY',
          title: 'Zones & Trades',
          subtitle:
              '${svc.zones.where((z) => z.isActive).length} active sectors across ${svc.zones.length} configured areas',
          trailing: OutlinedButton.icon(
            onPressed: onJumpToControls,
            icon: const Icon(Icons.add_location_alt_outlined, size: 16),
            label: const Text('Add Zone in Controls'),
          ),
        ),
        const SizedBox(height: 16),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Service Trades Supply & Demand',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 12),
              for (final t in AdminConfig.trades) ...[
                Builder(
                  builder: (_) {
                    final techCount =
                        svc.workers.where((w) => w.trade == t.id).length;
                    final onlineCount = svc.workers
                        .where((w) => w.trade == t.id && w.isOnline && !w.isSuspended)
                        .length;
                    final jobCount =
                        svc.jobs.where((j) => j.trade == t.id).length;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AdminPalette.obsidian,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminPalette.hairline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${t.labelEn} (${t.labelUr})',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AdminPalette.ink,
                              ),
                            ),
                          ),
                          Wrap(
                            spacing: 6,
                            children: [
                              AdminStatusPill.sky('$techCount Ustads'),
                              AdminStatusPill.emerald('$onlineCount Online'),
                              AdminStatusPill.orange('$jobCount Jobs'),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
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
              Text(
                'Configured Neighborhood Sectors',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 12),
              for (final z in svc.zones)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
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
                              '${z.zone} • (${z.lat.toStringAsFixed(4)}, ${z.lng.toStringAsFixed(4)})',
                              style: TextStyle(
                                fontSize: 11,
                                color: AdminPalette.mutedInk,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AdminStatusPill.indigo('${z.surgeMultiplier.toStringAsFixed(2)}x'),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () async {
                          final res =
                              await svc.upsertZone(z.copyWith(isActive: !z.isActive));
                          if (context.mounted) showAdminFeedback(context, res);
                        },
                        child: z.isActive
                            ? AdminStatusPill.emerald('Active')
                            : AdminStatusPill.neutral('Paused'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// REVENUE & UNIT ECONOMICS
// =============================================================================

class AdminRevenueTab extends StatelessWidget {
  const AdminRevenueTab({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final verifiedTxs =
        svc.passTransactions.where((p) => p.status == 'verified').toList();
    final passRev = verifiedTxs.fold<int>(0, (sum, p) => sum + p.amountPkr);
    final pendingRev = svc.passTransactions
        .where((p) => p.status == 'pending')
        .fold<int>(0, (sum, p) => sum + p.amountPkr);
    final completedJobs =
        svc.jobs.where((j) => j.status == 'completed').toList();
    final completedGmv =
        completedJobs.fold<int>(0, (sum, j) => sum + j.effectivePricePkr);

    final byProvider = <String, int>{};
    for (final tx in verifiedTxs) {
      byProvider[tx.provider] = (byProvider[tx.provider] ?? 0) + tx.amountPkr;
    }

    final banners = buildSectionErrorBanners(svc, {
      'pass_transactions': 'Pass Transactions',
      'job_requests': 'Jobs',
    });

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...banners,
        if (banners.isNotEmpty) const SizedBox(height: 12),
        _TabSectionHeader(
          eyebrow: 'MONEY · ZERO-COMMISSION PASS & GMV',
          title: 'Revenue & Unit Economics',
          subtitle:
              'Verified Pass SaaS revenue vs direct customer-to-technician completed GMV',
          trailing: OutlinedButton.icon(
            onPressed: verifiedTxs.isEmpty
                ? null
                : () => _exportCsvToClipboardAndDownload(
                      context: context,
                      filenameLabel: 'verified pass revenue',
                      rowCount: verifiedTxs.length,
                      lines: [
                        'id,worker,provider,reference_code,plan_days,amount_pkr,created_at',
                        for (final tx in verifiedTxs)
                          [
                            _csvCell(tx.id),
                            _csvCell(tx.workerName),
                            _csvCell(tx.provider),
                            _csvCell(tx.referenceCode),
                            '${tx.planDays}',
                            '${tx.amountPkr}',
                            _csvCell(tx.createdAt.toIso8601String()),
                          ].join(','),
                      ],
                    ),
            icon: const Icon(Icons.download_outlined, size: 16),
            label: const Text('Export Ledger CSV'),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _RevenueMetricBox(
              label: 'Verified Pass Revenue',
              value: formatPkr(passRev),
              accent: AdminPalette.indigo,
            ),
            _RevenueMetricBox(
              label: 'Pending Pass Approvals',
              value: formatPkr(pendingRev),
              accent: AdminPalette.amber,
            ),
            _RevenueMetricBox(
              label: 'Direct Completed GMV (0% Cut)',
              value: formatPkr(completedGmv),
              accent: AdminPalette.emerald,
            ),
          ],
        ),
        const SizedBox(height: 16),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Verified Pass Revenue by Payment Method',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (byProvider.isEmpty)
                Text(
                  'No verified pass transactions yet.',
                  style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                )
              else
                for (final e in byProvider.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AdminPalette.obsidian,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminPalette.hairline),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            e.key.toUpperCase(),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AdminPalette.ink,
                            ),
                          ),
                          AdminStatusPill.indigo(formatPkr(e.value)),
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

class _RevenueMetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;

  const _RevenueMetricBox({
    required this.label,
    required this.value,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: AdminCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: AdminPalette.mutedInk,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// BROADCASTS
// =============================================================================

class AdminBroadcastsTab extends StatefulWidget {
  const AdminBroadcastsTab({super.key});

  @override
  State<AdminBroadcastsTab> createState() => _AdminBroadcastsTabState();
}

class _AdminBroadcastsTabState extends State<AdminBroadcastsTab> {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl = TextEditingController();
  String _audience = 'all_workers';
  String? _zoneId;
  bool _sending = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    if (_zoneId == null && svc.zones.isNotEmpty) {
      _zoneId = svc.zones.first.id;
    }
    final banners = buildSectionErrorBanners(svc, {'broadcasts': 'Broadcasts'});

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...banners,
        if (banners.isNotEmpty) const SizedBox(height: 12),
        const _TabSectionHeader(
          eyebrow: 'COMMUNICATION · PUSH & IN-APP',
          title: 'Broadcasts',
          subtitle:
              'Publish targeted announcements to UstadPlace Customer & Pro apps',
        ),
        const SizedBox(height: 16),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DropdownButtonFormField<String>(
                initialValue: _audience,
                decoration: const InputDecoration(labelText: 'Audience'),
                items: const [
                  DropdownMenuItem(
                      value: 'all_workers',
                      child: Text('All Technicians (Ustads)')),
                  DropdownMenuItem(
                      value: 'online_workers',
                      child: Text('Online Technicians Only')),
                  DropdownMenuItem(
                      value: 'all_customers', child: Text('All Customers')),
                  DropdownMenuItem(
                      value: 'zone', child: Text('Specific Pilot Zone')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _audience = v);
                },
              ),
              if (_audience == 'zone' && svc.zones.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: svc.zones.any((z) => z.id == _zoneId)
                      ? _zoneId
                      : svc.zones.first.id,
                  decoration: const InputDecoration(labelText: 'Pilot Zone'),
                  items: [
                    for (final z in svc.zones)
                      DropdownMenuItem(value: z.id, child: Text(z.nameEn)),
                  ],
                  onChanged: (v) => setState(() => _zoneId = v),
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _titleCtrl,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bodyCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Message Body'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _sending
                      ? null
                      : () async {
                          if (_titleCtrl.text.trim().isEmpty ||
                              _bodyCtrl.text.trim().isEmpty) {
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
                            title: 'Publish Broadcast',
                            message:
                                'Send "${_titleCtrl.text.trim()}" to $_audience?',
                            confirmLabel: 'Publish',
                          );
                          if (confirm?.confirmed != true || !mounted) return;
                          setState(() => _sending = true);
                          final res = await svc.sendBroadcast(
                            title: _titleCtrl.text.trim(),
                            body: _bodyCtrl.text.trim(),
                            audience: _audience,
                            zoneId: _zoneId,
                          );
                          if (!mounted) return;
                          setState(() => _sending = false);
                          if (res.ok) {
                            _titleCtrl.clear();
                            _bodyCtrl.clear();
                          }
                          showAdminFeedback(context, res);
                        },
                  icon: const Icon(Icons.campaign_outlined, size: 17),
                  label: const Text('Publish Broadcast'),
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
                'Published Broadcasts (${svc.broadcasts.length})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (svc.broadcasts.isEmpty)
                Text(
                  'No broadcasts published yet.',
                  style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                )
              else
                for (final b in svc.broadcasts)
                  Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AdminPalette.obsidian,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AdminPalette.hairline),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                b.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AdminPalette.ink,
                                ),
                              ),
                            ),
                            AdminStatusPill.orange(b.audience),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          b.body,
                          style: TextStyle(
                            fontSize: 12,
                            color: AdminPalette.mutedInk,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'By ${b.senderName} • ${formatShortDate(b.createdAt)}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: AdminPalette.sidebarMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// ADMINS & ROLES
// =============================================================================

class AdminRolesTab extends StatelessWidget {
  const AdminRolesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final admins = svc.adminUsers;
    final banners = buildSectionErrorBanners(svc, {'profiles': 'Profiles'});

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...banners,
        if (banners.isNotEmpty) const SizedBox(height: 12),
        _TabSectionHeader(
          eyebrow: 'SYSTEM · ACCESS CONTROL',
          title: 'Admins & Roles',
          subtitle:
              'Console access is enforced by Supabase Auth app_metadata.role = "admin"',
          trailing: AdminConfig.isProduction
              ? AdminStatusPill.rose('PRODUCTION')
              : AdminStatusPill.sky(AdminConfig.envLabel),
        ),
        const SizedBox(height: 16),
        AdminCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Active Operator Session',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Signed in as: ${svc.adminEmail}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'All destructive actions require confirmation, audit reason, and server-side SECURITY DEFINER RPC validation.',
                style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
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
                'Admin Accounts in Profiles (${admins.length})',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AdminPalette.ink,
                ),
              ),
              const SizedBox(height: 10),
              if (admins.isEmpty)
                Text(
                  'No profile rows with role=admin loaded.',
                  style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                )
              else
                for (final a in admins)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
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
                                a.fullName,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AdminPalette.ink,
                                ),
                              ),
                              Text(
                                '${a.phone.isEmpty ? a.id : a.phone} • Added ${formatShortDate(a.createdAt)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                        AdminStatusPill.orange('ADMIN'),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// AUDIT LOG
// =============================================================================

class AdminAuditLogTab extends StatefulWidget {
  final String externalSearch;

  const AdminAuditLogTab({super.key, this.externalSearch = ''});

  @override
  State<AdminAuditLogTab> createState() => _AdminAuditLogTabState();
}

class _AdminAuditLogTabState extends State<AdminAuditLogTab> {
  String _search = '';
  int _sourceFilter = 0; // 0=All, 1=Admin Audit, 2=Pro Duty & Field Sync

  @override
  void initState() {
    super.initState();
    _search = widget.externalSearch;
  }

  @override
  void didUpdateWidget(covariant AdminAuditLogTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.externalSearch != widget.externalSearch) {
      setState(() => _search = widget.externalSearch);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final q = _search.trim().toLowerCase();
    final combined = <AdminAuditItem>[
      if (_sourceFilter == 0 || _sourceFilter == 1) ...svc.auditLogs,
      if (_sourceFilter == 0 || _sourceFilter == 2) ...svc.liveActivity,
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final filtered = combined.where((log) {
      if (q.isEmpty) return true;
      return log.action.toLowerCase().contains(q) ||
          log.targetType.toLowerCase().contains(q) ||
          log.targetId.toLowerCase().contains(q) ||
          log.actorName.toLowerCase().contains(q) ||
          log.reason.toLowerCase().contains(q) ||
          log.detail.toLowerCase().contains(q);
    }).toList();

    final banners =
        buildSectionErrorBanners(svc, {'admin_audit_logs': 'Audit Log'});

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        ...banners,
        if (banners.isNotEmpty) const SizedBox(height: 12),
        _TabSectionHeader(
          eyebrow: 'SYSTEM · IMMUTABLE TRAIL & LIVE TELEMETRY',
          title: 'Admin Audit Log',
          subtitle:
              'Admin actions (${svc.auditLogs.length}) + live UstadPro Online/Offline sync (${svc.liveActivity.length})',
          trailing: OutlinedButton.icon(
            onPressed: filtered.isEmpty
                ? null
                : () => _exportCsvToClipboardAndDownload(
                      context: context,
                      filenameLabel: 'audit log',
                      rowCount: filtered.length,
                      lines: [
                        'id,actor,action,target_type,target_id,reason,detail,created_at',
                        for (final l in filtered)
                          [
                            _csvCell(l.id),
                            _csvCell(l.actorName),
                            _csvCell(l.action),
                            _csvCell(l.targetType),
                            _csvCell(l.targetId),
                            _csvCell(l.reason),
                            _csvCell(l.detail),
                            _csvCell(l.createdAt.toIso8601String()),
                          ].join(','),
                      ],
                    ),
            icon: const Icon(Icons.download_outlined, size: 16),
            label: const Text('Export CSV'),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text('All Activity (${svc.auditLogs.length + svc.liveActivity.length})'),
              selected: _sourceFilter == 0,
              onSelected: (_) => setState(() => _sourceFilter = 0),
            ),
            ChoiceChip(
              label: Text('Admin Audit (${svc.auditLogs.length})'),
              selected: _sourceFilter == 1,
              onSelected: (_) => setState(() => _sourceFilter = 1),
            ),
            ChoiceChip(
              label: Text('Pro Duty & Live Sync (${svc.liveActivity.length})'),
              selected: _sourceFilter == 2,
              onSelected: (_) => setState(() => _sourceFilter = 2),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          onChanged: (v) => setState(() => _search = v),
          decoration: const InputDecoration(
            hintText: 'Filter by action, target, actor, or reason...',
            prefixIcon: Icon(Icons.search, size: 17),
            isDense: true,
          ),
        ),
        const SizedBox(height: 12),
        AdminCard(
          child: filtered.isEmpty
              ? Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Text(
                    'No audit log entries match this filter.',
                    style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                  ),
                )
              : Column(
                  children: [
                    for (final log in filtered)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminPalette.obsidian,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminPalette.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${log.action} • ${log.targetType}:${log.targetId}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AdminPalette.ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  formatShortDate(log.createdAt),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AdminPalette.sidebarMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Actor: ${log.actorName}',
                              style: TextStyle(
                                fontSize: 11,
                                color: AdminPalette.mutedInk,
                              ),
                            ),
                            if (log.reason.isNotEmpty)
                              Text(
                                'Reason: ${log.reason}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.orange,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (log.detail.isNotEmpty)
                              Text(
                                log.detail,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.mutedInk,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}
