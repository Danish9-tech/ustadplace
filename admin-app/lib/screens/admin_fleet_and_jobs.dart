import 'package:flutter/material.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';

class AdminFleetKycTab extends StatefulWidget {
  final int initialSegment;

  const AdminFleetKycTab({super.key, this.initialSegment = 0});

  @override
  State<AdminFleetKycTab> createState() => _AdminFleetKycTabState();
}

class _AdminFleetKycTabState extends State<AdminFleetKycTab> {
  late int _segment;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment;
  }

  @override
  void didUpdateWidget(covariant AdminFleetKycTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      _segment = widget.initialSegment;
    }
  }

  Future<void> _openRejectKycDialog(AdminWorker w) async {
    final ctrl = TextEditingController(text: 'Unclear CNIC or live selfie mismatch');
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminPalette.card,
        title: Text('Reject KYC • ${w.fullName}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
        content: TextField(
          controller: ctrl,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Rejection Reason'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: AdminPalette.rose),
            child: const Text('Reject KYC'),
          ),
        ],
      ),
    );
    if (reason != null && reason.isNotEmpty && mounted) {
      final res = await AdminSupabaseService.instance.reviewKyc(
        workerId: w.id,
        approve: false,
        reason: reason,
      );
      if (mounted) showAdminFeedback(context, res);
    }
  }

  Future<void> _openEditWorkerDialog(AdminWorker w) async {
    final svc = AdminSupabaseService.instance;
    final nameCtrl = TextEditingController(text: w.fullName);
    final rateCtrl = TextEditingController(text: w.startingRatePkr.toString());
    final expCtrl = TextEditingController(text: w.experienceYears.toString());
    final bioCtrl = TextEditingController(text: w.bioEn);
    String trade = w.trade;
    String sectorId = svc.zones.any((z) => z.id == w.neighborhoodId)
        ? w.neighborhoodId
        : (svc.zones.isNotEmpty ? svc.zones.first.id : w.neighborhoodId);
    bool isOnline = w.isOnline;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: Text('Edit Technician • ${w.fullName}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Full Name')),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: AdminConfig.trades.any((t) => t.id == trade) ? trade : AdminConfig.trades.first.id,
                  decoration: const InputDecoration(labelText: 'Primary Trade'),
                  items: [
                    for (final t in AdminConfig.trades)
                      DropdownMenuItem(value: t.id, child: Text(t.labelEn)),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => trade = v);
                  },
                ),
                if (svc.zones.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: sectorId,
                    decoration: const InputDecoration(labelText: 'Pilot Sector'),
                    items: [
                      for (final z in svc.zones)
                        DropdownMenuItem(value: z.id, child: Text(z.nameEn)),
                    ],
                    onChanged: (v) {
                      if (v != null) setModalState(() => sectorId = v);
                    },
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Base Rate (PKR)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: expCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Experience (Yrs)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(controller: bioCtrl, maxLines: 2, decoration: const InputDecoration(labelText: 'Skills & Bio')),
                const SizedBox(height: 8),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Technician Online for Dispatch', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                  value: isOnline,
                  onChanged: (v) => setModalState(() => isOnline = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Save Changes')),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final res = await svc.updateWorkerDetails(
        workerId: w.id,
        fullName: nameCtrl.text.trim().isEmpty ? w.fullName : nameCtrl.text.trim(),
        trade: trade,
        startingRatePkr: int.tryParse(rateCtrl.text) ?? w.startingRatePkr,
        experienceYears: int.tryParse(expCtrl.text) ?? w.experienceYears,
        neighborhoodId: sectorId,
        isOnline: isOnline,
        bioEn: bioCtrl.text.trim(),
      );
      if (mounted) showAdminFeedback(context, res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final query = _search.trim().toLowerCase();
    final filteredWorkers = svc.workers.where((w) {
      if (query.isEmpty) return true;
      return w.fullName.toLowerCase().contains(query) ||
          w.phone.toLowerCase().contains(query) ||
          w.trade.toLowerCase().contains(query) ||
          w.cnicNumber.toLowerCase().contains(query);
    }).toList();

    // Per-section error banners — Fleet & KYC tab sections
    final fleetSections = {
      'worker_profiles': 'Technicians',
      'pass_transactions': 'Passes',
    };
    final sectionBanners = svc.sectionErrors.entries
        .where((e) => fleetSections.containsKey(e.key))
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
                      '${fleetSections[e.key]} failed: ${e.value}',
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

    final kycWorkers = [...filteredWorkers]
      ..sort((a, b) {
        if (a.kycStatus == 'pending' && b.kycStatus != 'pending') return -1;
        if (b.kycStatus == 'pending' && a.kycStatus != 'pending') return 1;
        return a.fullName.compareTo(b.fullName);
      });

    return Column(
      children: [
        ...sectionBanners,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              _SegmentedRow(
                selected: _segment,
                labels: [
                  'KYC (${svc.workers.where((w) => w.kycStatus == 'pending').length})',
                  'Fleet (${svc.workers.length})',
                  'Passes (${svc.passTransactions.where((p) => p.status == 'pending').length})',
                ],
                onSelect: (idx) => setState(() => _segment = idx),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 18),
                  hintText: 'Search technician name, trade, phone, or CNIC...',
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              if (_segment == 0) ...[
                for (final w in kycWorkers) ...[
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
                                  Text(w.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                                  Text(
                                    '${AdminConfig.tradeLabel(w.trade)} • ${w.phone} • CNIC ${maskCnic(w.cnicNumber)}',
                                    style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                                  ),
                                ],
                              ),
                            ),
                            w.kycStatus == 'verified'
                                ? AdminStatusPill.emerald('Verified')
                                : w.kycStatus == 'rejected'
                                    ? AdminStatusPill.rose('Rejected')
                                    : AdminStatusPill.amber('Pending KYC'),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(child: StoragePhotoTile(label: 'CNIC Front', rawUrl: w.kycFrontUrl)),
                            const SizedBox(width: 8),
                            Expanded(child: StoragePhotoTile(label: 'CNIC Back', rawUrl: w.kycBackUrl)),
                            const SizedBox(width: 8),
                            Expanded(child: StoragePhotoTile(label: 'Live Selfie', rawUrl: w.kycSelfieUrl)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                onPressed: () async {
                                  final res = await svc.reviewKyc(workerId: w.id, approve: true);
                                  if (context.mounted) showAdminFeedback(context, res);
                                },
                                icon: const Icon(Icons.check_circle_outline, size: 16),
                                label: const Text('Approve + Trial'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () => _openRejectKycDialog(w),
                              child: const Text('Reject', style: TextStyle(color: AdminPalette.rose)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ] else if (_segment == 1) ...[
                for (final w in filteredWorkers) ...[
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(w.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                                  Text(
                                    '${AdminConfig.tradeLabel(w.trade)} • ${formatPkr(w.startingRatePkr)} • ${w.rating.toStringAsFixed(1)}★ (${w.completedJobs} jobs)',
                                    style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                                  ),
                                ],
                              ),
                            ),
                            if (w.isSuspended)
                              AdminStatusPill.rose('Suspended')
                            else if (w.isOnline)
                              AdminStatusPill.emerald('Online')
                            else
                              AdminStatusPill.neutral('Offline'),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            AdminStatusPill.sky('Pass: ${w.passDaysRemaining}d left'),
                            const SizedBox(width: 6),
                            AdminStatusPill.neutral(w.neighborhoodId),
                            const Spacer(),
                            Switch.adaptive(
                              value: w.isOnline,
                              onChanged: (val) async {
                                final res = await svc.updateWorkerDetails(
                                  workerId: w.id,
                                  fullName: w.fullName,
                                  trade: w.trade,
                                  startingRatePkr: w.startingRatePkr,
                                  experienceYears: w.experienceYears,
                                  neighborhoodId: w.neighborhoodId,
                                  isOnline: val,
                                  bioEn: w.bioEn,
                                );
                                if (context.mounted) showAdminFeedback(context, res);
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _openEditWorkerDialog(w),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                              label: const Text('Edit'),
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                final res = await svc.grantPass(workerId: w.id, days: 7);
                                if (context.mounted) showAdminFeedback(context, res);
                              },
                              child: const Text('+7d Pass'),
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                final res = await svc.grantPass(workerId: w.id, days: 30);
                                if (context.mounted) showAdminFeedback(context, res);
                              },
                              child: const Text('+30d Pass'),
                            ),
                            OutlinedButton(
                              onPressed: () async {
                                final res = await svc.setWorkerSuspension(
                                  workerId: w.id,
                                  suspended: !w.isSuspended,
                                  reason: w.isSuspended ? null : 'Admin hold',
                                );
                                if (context.mounted) showAdminFeedback(context, res);
                              },
                              child: Text(
                                w.isSuspended ? 'Reinstate' : 'Suspend',
                                style: TextStyle(color: w.isSuspended ? AdminPalette.emerald : AdminPalette.rose),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ] else ...[
                if (svc.passTransactions.isEmpty)
                  const AdminCard(
                    child: Text('No pass transactions submitted yet.', style: TextStyle(fontSize: 13, color: AdminPalette.mutedInk)),
                  )
                else
                  for (final tx in svc.passTransactions) ...[
                    AdminCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  '${tx.workerName} • ${formatPkr(tx.amountPkr)}',
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                                ),
                              ),
                              tx.status == 'verified'
                                  ? AdminStatusPill.emerald('Verified')
                                  : tx.status == 'rejected'
                                      ? AdminStatusPill.rose('Rejected')
                                      : AdminStatusPill.amber('Pending'),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${tx.provider.toUpperCase()} • ${tx.daysGranted} days • Ref ${tx.referenceCode}',
                            style: const TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                          ),
                          if (tx.proofUrl != null && tx.proofUrl!.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            StoragePhotoTile(label: 'Payment Receipt', rawUrl: tx.proofUrl),
                          ],
                          if (tx.status == 'pending') ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton(
                                    onPressed: () async {
                                      final res = await svc.verifyPassTx(txId: tx.id, approve: true);
                                      if (context.mounted) showAdminFeedback(context, res);
                                    },
                                    child: const Text('Verify & Activate Pass'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () async {
                                    final res = await svc.verifyPassTx(
                                      txId: tx.id,
                                      approve: false,
                                      note: 'Invalid reference',
                                    );
                                    if (context.mounted) showAdminFeedback(context, res);
                                  },
                                  child: const Text('Reject', style: TextStyle(color: AdminPalette.rose)),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class AdminJobsUsersTab extends StatefulWidget {
  final int initialSegment;

  const AdminJobsUsersTab({super.key, this.initialSegment = 0});

  @override
  State<AdminJobsUsersTab> createState() => _AdminJobsUsersTabState();
}

class _AdminJobsUsersTabState extends State<AdminJobsUsersTab> {
  late int _segment;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment;
  }

  @override
  void didUpdateWidget(covariant AdminJobsUsersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      _segment = widget.initialSegment;
    }
  }

  Future<void> _openJobInspector(AdminJob job) async {
    final svc = AdminSupabaseService.instance;
    final jobBids = svc.bids.where((b) => b.jobId == job.id).toList();
    final assignableWorkers = svc.workers.where((w) => !w.isSuspended).toList();
    String? selectedWorker = job.assignedWorkerId ??
        (assignableWorkers.isNotEmpty ? assignableWorkers.first.id : null);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AdminPalette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(job.titleEn, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    IconButton(onPressed: () => Navigator.of(ctx).pop(), icon: const Icon(Icons.close)),
                  ],
                ),
                Text(
                  '${job.customerName} (${job.customerPhone}) • ${job.addressNote}',
                  style: const TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    AdminStatusPill.sky('Status: ${job.status}'),
                    AdminStatusPill.emerald('Offer: ${formatPkr(job.offerPricePkr)}'),
                    if (job.startPin != null && job.startPin!.isNotEmpty)
                      AdminStatusPill.amber('PIN: ${job.startPin}'),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Bids Submitted (${jobBids.length})', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                if (jobBids.isEmpty)
                  const Text('No bids placed on this request yet.', style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk))
                else
                  for (final b in jobBids)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AdminPalette.canvas,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AdminPalette.hairline),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${b.workerName} • ETA ${b.etaMinutes}m\n${b.note}',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          Text(formatPkr(b.amountPkr), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12)),
                        ],
                      ),
                    ),
                const SizedBox(height: 12),
                if (assignableWorkers.isNotEmpty) ...[
                  DropdownButtonFormField<String>(
                    value: selectedWorker,
                    decoration: const InputDecoration(labelText: 'Reassign Technician'),
                    items: [
                      for (final w in assignableWorkers)
                        DropdownMenuItem(
                          value: w.id,
                          child: Text('${w.fullName} (${AdminConfig.tradeLabel(w.trade)})'),
                        ),
                    ],
                    onChanged: (v) => setSheetState(() => selectedWorker = v),
                  ),
                  const SizedBox(height: 10),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: selectedWorker == null
                            ? null
                            : () async {
                                Navigator.of(ctx).pop();
                                final res = await svc.overrideJob(
                                  jobId: job.id,
                                  action: 'reassign',
                                  workerId: selectedWorker,
                                  reason: 'Admin App dispatch override',
                                );
                                if (mounted) showAdminFeedback(context, res);
                              },
                        child: const Text('Reassign'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () async {
                          Navigator.of(ctx).pop();
                          final res = await svc.overrideJob(
                            jobId: job.id,
                            action: 'force_complete',
                            reason: 'Completed via Admin App',
                          );
                          if (mounted) showAdminFeedback(context, res);
                        },
                        child: const Text('Force Complete'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton(
                      onPressed: () async {
                        Navigator.of(ctx).pop();
                        final res = await svc.overrideJob(
                          jobId: job.id,
                          action: 'cancel',
                          reason: 'Cancelled via Admin App',
                        );
                        if (mounted) showAdminFeedback(context, res);
                      },
                      child: const Text('Cancel', style: TextStyle(color: AdminPalette.rose)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openResolveTicketDialog(AdminSupportTicket t) async {
    final noteCtrl = TextEditingController(text: t.adminNote ?? 'Resolved by Admin Operations.');
    String status = 'resolved';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: Text('Ticket • ${t.subject}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: 'Resolution Status'),
                items: const [
                  DropdownMenuItem(value: 'investigating', child: Text('Investigating')),
                  DropdownMenuItem(value: 'resolved', child: Text('Resolved')),
                ],
                onChanged: (v) {
                  if (v != null) setModalState(() => status = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Admin Response Note'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
            ElevatedButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Update Ticket')),
          ],
        ),
      ),
    );
    if (ok == true && mounted) {
      final res = await AdminSupabaseService.instance.resolveTicket(
        ticketId: t.id,
        status: status,
        adminNote: noteCtrl.text.trim(),
      );
      if (mounted) showAdminFeedback(context, res);
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final query = _search.trim().toLowerCase();

    // Per-section error banners — Jobs & Users tab sections
    final jobsSections = {
      'job_requests': 'Jobs',
      'profiles': 'Customers',
      'reviews': 'Reviews',
      'support_tickets': 'SOS Tickets',
    };
    final sectionBanners = svc.sectionErrors.entries
        .where((e) => jobsSections.containsKey(e.key))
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
                      '${jobsSections[e.key]} failed: ${e.value}',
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

    return Column(
      children: [
        ...sectionBanners,
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Column(
            children: [
              _SegmentedRow(
                selected: _segment,
                labels: [
                  'Jobs (${svc.jobs.length})',
                  'Users (${svc.userAccounts.length})',
                  'Reviews (${svc.reviews.length})',
                  'SOS (${svc.supportTickets.where((t) => t.status != 'resolved').length})',
                ],
                onSelect: (idx) => setState(() => _segment = idx),
              ),
              const SizedBox(height: 10),
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search, size: 18),
                  hintText: 'Filter jobs, customers, reviews, or support tickets...',
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
            children: [
              if (_segment == 0) ...[
                for (final j in svc.jobs.where((j) =>
                    query.isEmpty ||
                    j.titleEn.toLowerCase().contains(query) ||
                    j.customerName.toLowerCase().contains(query))) ...[
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(j.titleEn, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            ),
                            j.status == 'completed'
                                ? AdminStatusPill.emerald('Completed')
                                : j.status == 'cancelled'
                                    ? AdminStatusPill.rose('Cancelled')
                                    : AdminStatusPill.sky(j.status.toUpperCase()),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${j.customerName} • ${AdminConfig.tradeLabel(j.trade)} • ${formatPkr(j.finalPricePkr ?? j.offerPricePkr)}',
                          style: const TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              j.neighborhoodId,
                              style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                            ),
                            ElevatedButton(
                              onPressed: () => _openJobInspector(j),
                              style: ElevatedButton.styleFrom(minimumSize: const Size(0, 36)),
                              child: const Text('Inspect & Override'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ] else if (_segment == 1) ...[
                for (final u in svc.userAccounts.where((u) =>
                    query.isEmpty ||
                    u.fullName.toLowerCase().contains(query) ||
                    u.phone.toLowerCase().contains(query))) ...[
                  AdminCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.fullName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                              Text(
                                '${u.phone} • Sector ${u.neighborhoodId} • Lang ${u.language.toUpperCase()}',
                                style: const TextStyle(fontSize: 11, color: AdminPalette.mutedInk),
                              ),
                            ],
                          ),
                        ),
                        u.role == 'admin'
                            ? AdminStatusPill.rose('ADMIN')
                            : u.role == 'worker'
                                ? AdminStatusPill.emerald('USTAD')
                                : AdminStatusPill.sky('CUSTOMER'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ] else if (_segment == 2) ...[
                for (final r in svc.reviews.where((r) =>
                    query.isEmpty ||
                    r.customerName.toLowerCase().contains(query) ||
                    r.comment.toLowerCase().contains(query))) ...[
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${r.customerName} • ${r.rating}★', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final res = await svc.deleteReview(
                                  reviewId: r.id,
                                  reason: 'Removed by Admin moderation',
                                );
                                if (context.mounted) showAdminFeedback(context, res);
                              },
                              icon: const Icon(Icons.delete_outline, size: 15, color: AdminPalette.rose),
                              label: const Text('Remove', style: TextStyle(color: AdminPalette.rose)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(r.comment, style: const TextStyle(fontSize: 12, color: AdminPalette.mutedInk)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ] else ...[
                for (final t in svc.supportTickets.where((t) =>
                    query.isEmpty ||
                    t.subject.toLowerCase().contains(query) ||
                    t.reporterName.toLowerCase().contains(query))) ...[
                  AdminCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(t.subject, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800)),
                            ),
                            t.status == 'resolved'
                                ? AdminStatusPill.emerald('Resolved')
                                : t.priority == 'sos'
                                    ? AdminStatusPill.rose('SOS OPEN')
                                    : AdminStatusPill.amber(t.status.toUpperCase()),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${t.reporterName} (${t.reporterRole}) • ${t.description}',
                          style: const TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: ElevatedButton(
                            onPressed: () => _openResolveTicketDialog(t),
                            style: ElevatedButton.styleFrom(minimumSize: const Size(0, 36)),
                            child: Text(t.status == 'resolved' ? 'Update Note' : 'Respond & Resolve'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentedRow extends StatelessWidget {
  final int selected;
  final List<String> labels;
  final ValueChanged<int> onSelect;

  const _SegmentedRow({
    required this.selected,
    required this.labels,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AdminPalette.subtleSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AdminPalette.hairline),
      ),
      child: Row(
        children: [
          for (int i = 0; i < labels.length; i++)
            Expanded(
              child: InkWell(
                onTap: () => onSelect(i),
                borderRadius: BorderRadius.circular(10),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                  decoration: BoxDecoration(
                    color: i == selected ? AdminPalette.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    labels[i],
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: i == selected ? FontWeight.w800 : FontWeight.w600,
                      color: i == selected ? AdminPalette.ink : AdminPalette.mutedInk,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
