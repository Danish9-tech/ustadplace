import 'package:flutter/material.dart';
import '../config/admin_config.dart';
import '../models/admin_models.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/admin_ui_kit.dart';

class _TabSegmentHeader extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final String searchHint;
  final ValueChanged<String> onSearchChanged;

  const _TabSegmentHeader({
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    required this.searchHint,
    required this.onSearchChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: AdminPalette.card,
        border: Border(bottom: BorderSide(color: AdminPalette.hairline)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(labels.length, (i) {
                final selected = i == selectedIndex;
                return Padding(
                  padding: EdgeInsets.only(right: i < labels.length - 1 ? 8 : 0),
                  child: InkWell(
                    onTap: () => onChanged(i),
                    borderRadius: BorderRadius.circular(12),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AdminPalette.orange
                            : AdminPalette.subtleSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? AdminPalette.orangeDark
                              : AdminPalette.hairline,
                        ),
                      ),
                      child: Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: selected ? Colors.white : AdminPalette.mutedInk,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            onChanged: onSearchChanged,
            decoration: InputDecoration(
              hintText: searchHint,
              prefixIcon: const Icon(Icons.search, size: 18),
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyQueueState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyQueueState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return AdminCard(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 32, color: AdminPalette.mutedInk),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
          ),
        ],
      ),
    );
  }
}

Future<void> _openNotesDialog({
  required BuildContext context,
  required String entityType,
  required String entityId,
  required String entityTitle,
}) async {
  final ctrl = TextEditingController();
  bool saving = false;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final svc = AdminSupabaseService.instance;
        final notes = svc.adminNotes
            .where((n) => n.entityType == entityType && n.entityId == entityId)
            .toList();

        return AlertDialog(
          backgroundColor: AdminPalette.card,
          title: Text(
            'Notes • $entityTitle',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (notes.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        'No internal admin notes yet.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AdminPalette.mutedInk,
                        ),
                      ),
                    )
                  else
                    ...notes.map(
                      (n) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AdminPalette.canvas,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminPalette.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  n.authorName,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  formatShortDate(n.createdAt),
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              n.note,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: ctrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Add internal note',
                      hintText: 'Logged to admin_notes & audit trail',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      final text = ctrl.text.trim();
                      if (text.isEmpty) return;
                      setModalState(() => saving = true);
                      final res = await svc.addAdminNote(
                        entityType: entityType,
                        entityId: entityId,
                        note: text,
                      );
                      if (!ctx.mounted) return;
                      setModalState(() => saving = false);
                      if (res.ok) {
                        ctrl.clear();
                      }
                      showAdminFeedback(ctx, res);
                    },
              child: Text(saving ? 'Saving...' : 'Save Note'),
            ),
          ],
        );
      },
    ),
  );
}

// =============================================================================
// 2. TECHNICIANS (USTADS)
// =============================================================================

class AdminTechniciansTab extends StatefulWidget {
  final int initialSegment;
  final String externalSearch;

  const AdminTechniciansTab({
    super.key,
    this.initialSegment = 0,
    this.externalSearch = '',
  });

  @override
  State<AdminTechniciansTab> createState() => _AdminTechniciansTabState();
}

class _AdminTechniciansTabState extends State<AdminTechniciansTab> {
  late int _segment;
  String _search = '';
  bool _busy = false;
  final Set<String> _revealedCnicIds = {};

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 4);
    _search = widget.externalSearch;
  }

  @override
  void didUpdateWidget(covariant AdminTechniciansTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      setState(() => _segment = widget.initialSegment.clamp(0, 4));
    }
    if (oldWidget.externalSearch != widget.externalSearch) {
      setState(() => _search = widget.externalSearch);
    }
  }

  Future<void> _runAction(Future<AdminActionResult> Function() action) async {
    setState(() => _busy = true);
    final res = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  Future<void> _confirmKyc(AdminWorker w, {required bool approve}) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: approve ? 'Approve KYC • ${w.fullName}' : 'Reject KYC • ${w.fullName}',
      message: approve
          ? 'Verify CNIC documents and grant the technician trial pass if eligible.'
          : 'Reject KYC application. Provide a clear reason shown to the technician.',
      confirmLabel: approve ? 'Approve KYC' : 'Reject KYC',
      destructive: !approve,
      showReasonField: true,
      requireReason: !approve,
      reasonLabel: approve ? 'Approval note (optional)' : 'Rejection reason',
    );
    if (confirm?.confirmed != true || !mounted) return;
    await _runAction(
      () => AdminSupabaseService.instance.reviewKyc(
        workerId: w.id,
        approve: approve,
        reason: confirm!.reason.isEmpty ? null : confirm.reason,
      ),
    );
  }

  Future<void> _confirmSuspend(AdminWorker w) async {
    final nextSuspended = !w.isSuspended;
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: nextSuspended
          ? 'Suspend Technician • ${w.fullName}'
          : 'Reinstate Technician • ${w.fullName}',
      message: nextSuspended
          ? 'Suspended technicians are forced offline and blocked from bidding.'
          : 'Restore account access so this technician can resume duty.',
      confirmLabel: nextSuspended ? 'Suspend' : 'Unsuspend',
      destructive: nextSuspended,
      showReasonField: true,
      requireReason: nextSuspended,
      reasonLabel: nextSuspended ? 'Suspension reason' : 'Reinstatement note',
    );
    if (confirm?.confirmed != true || !mounted) return;
    await _runAction(
      () => AdminSupabaseService.instance.setWorkerSuspension(
        workerId: w.id,
        suspended: nextSuspended,
        reason: confirm!.reason.isEmpty ? null : confirm.reason,
      ),
    );
  }

  Future<void> _confirmOnlineToggle(AdminWorker w) async {
    final nextOnline = !w.isOnline;
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: nextOnline
          ? 'Set Online • ${w.fullName}'
          : 'Force Offline • ${w.fullName}',
      message: nextOnline
          ? 'Mark technician available on the dispatch map.'
          : 'Immediately remove technician from live dispatch visibility.',
      confirmLabel: nextOnline ? 'Set Online' : 'Force Offline',
      destructive: !nextOnline,
      showReasonField: true,
      reasonLabel: 'Audit reason',
      initialReason: nextOnline ? 'Admin enabled duty' : 'Admin forced offline',
    );
    if (confirm?.confirmed != true || !mounted) return;
    await _runAction(
      () => AdminSupabaseService.instance.setWorkerOnline(
        workerId: w.id,
        isOnline: nextOnline,
        reason: confirm!.reason.isEmpty ? 'Admin duty override' : confirm.reason,
      ),
    );
  }

  Future<void> _openEditTradeRateDialog(AdminWorker w) async {
    String selectedTrade = AdminConfig.trades.any((t) => t.id == w.trade)
        ? w.trade
        : AdminConfig.trades.first.id;
    final rateCtrl = TextEditingController(text: '${w.startingRatePkr}');
    final reasonCtrl = TextEditingController();
    String? errorText;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: Text(
            'Edit Trade & Rate • ${w.fullName}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedTrade,
                  decoration: const InputDecoration(labelText: 'Primary Trade'),
                  items: AdminConfig.trades
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text(t.labelEn),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedTrade = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: rateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Base Rate (PKR)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  decoration: InputDecoration(
                    labelText: 'Audit reason *',
                    errorText: errorText,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final rate = int.tryParse(rateCtrl.text.trim());
                if (rate == null || rate <= 0) {
                  setModalState(() => errorText = 'Enter a valid positive PKR rate.');
                  return;
                }
                if (reasonCtrl.text.trim().isEmpty) {
                  setModalState(() => errorText = 'Audit reason is required.');
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
    if (saved != true || !mounted) return;
    final rate = int.parse(rateCtrl.text.trim());
    await _runAction(
      () => AdminSupabaseService.instance.editWorkerTradeRate(
        workerId: w.id,
        trade: selectedTrade,
        startingRatePkr: rate,
        reason: reasonCtrl.text.trim(),
      ),
    );
  }

  Future<void> _openExtendPassDialog(AdminWorker w) async {
    int selectedDays = 7;
    final reasonCtrl = TextEditingController();
    String? errorText;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: Text(
            'Extend Pass • ${w.fullName}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  w.passExpiresAt != null
                      ? 'Current expiry: ${formatShortDate(w.passExpiresAt!)}'
                      : 'No active pass on record.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AdminPalette.mutedInk,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: selectedDays,
                  decoration: const InputDecoration(labelText: 'Days to Grant'),
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('7 Days (Weekly)')),
                    DropdownMenuItem(value: 15, child: Text('15 Days')),
                    DropdownMenuItem(value: 30, child: Text('30 Days (Monthly)')),
                    DropdownMenuItem(value: 60, child: Text('60 Days')),
                  ],
                  onChanged: (v) {
                    if (v != null) setModalState(() => selectedDays = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: 'Reason (audit log) *',
                    errorText: errorText,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (reasonCtrl.text.trim().isEmpty) {
                  setModalState(() => errorText = 'Reason is required.');
                  return;
                }
                Navigator.of(ctx).pop(true);
              },
              child: Text('Grant +$selectedDays Days'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await _runAction(
      () => AdminSupabaseService.instance.extendWorkerPass(
        workerId: w.id,
        days: selectedDays,
        reason: reasonCtrl.text.trim(),
      ),
    );
  }

  Future<void> _openRegisterTechnicianDialog() async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final blocksCtrl = TextEditingController(text: 'johar-7');
    final cnicCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String selectedTrade = AdminConfig.trades.first.id;
    String? errorText;
    bool saving = false;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: const Text(
            'Register New Technician',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name *',
                      hintText: 'e.g. Tariq Mahmood',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number *',
                      hintText: '+92 300 1234567',
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: selectedTrade,
                    decoration:
                        const InputDecoration(labelText: 'Trade Category *'),
                    items: AdminConfig.trades
                        .map(
                          (t) => DropdownMenuItem(
                            value: t.id,
                            child: Text(t.labelEn),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setModalState(() => selectedTrade = v);
                    },
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: blocksCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Operating Blocks (comma-separated)',
                      hintText: 'johar-7, johar-13',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: cnicCtrl,
                    decoration: const InputDecoration(
                      labelText: 'CNIC (optional)',
                      hintText: '42101-1234567-1',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'In-person Onboarding Notes (optional)',
                      hintText: 'Verified tools & CNIC in person',
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      errorText!,
                      style: TextStyle(
                        color: AdminPalette.rose,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: Text(saving ? 'Registering...' : 'Register & Verify'),
              onPressed: saving
                  ? null
                  : () async {
                      final name = nameCtrl.text.trim();
                      final phone = phoneCtrl.text.trim();
                      if (name.length < 2) {
                        setModalState(
                          () => errorText = 'Full name is required.',
                        );
                        return;
                      }
                      if (phone.length < 10) {
                        setModalState(
                          () => errorText = 'Valid phone number is required.',
                        );
                        return;
                      }
                      final blocks = blocksCtrl.text
                          .split(',')
                          .map((b) => b.trim())
                          .where((b) => b.isNotEmpty)
                          .toList();
                      setModalState(() {
                        saving = true;
                        errorText = null;
                      });
                      final res = await AdminSupabaseService.instance
                          .registerTechnician(
                        fullName: name,
                        phone: phone,
                        trade: selectedTrade,
                        operatingBlocks: blocks,
                        cnicNumber: cnicCtrl.text.trim(),
                        notes: notesCtrl.text.trim(),
                      );
                      if (!ctx.mounted) return;
                      if (res.ok) {
                        Navigator.of(ctx).pop(true);
                        if (mounted) showAdminFeedback(context, res);
                      } else {
                        setModalState(() {
                          saving = false;
                          errorText = res.error ?? 'Registration failed.';
                        });
                      }
                    },
            ),
          ],
        ),
      ),
    );
    nameCtrl.dispose();
    phoneCtrl.dispose();
    blocksCtrl.dispose();
    cnicCtrl.dispose();
    notesCtrl.dispose();
    if (created == true && mounted) {
      setState(() {});
    }
  }

  AdminStatusPill _kycPill(String kycStatus) {
    switch (kycStatus) {
      case 'verified':
        return AdminStatusPill.emerald('KYC Verified');
      case 'rejected':
        return AdminStatusPill.rose('KYC Rejected');
      default:
        return AdminStatusPill.amber('KYC Pending');
    }
  }

  AdminStatusPill _passPill(AdminWorker w) {
    if (w.isPassExpired) return AdminStatusPill.rose('Pass Expired');
    if (w.isPassExpiringSoon) {
      return AdminStatusPill.amber('Pass ${w.passDaysRemaining}d left');
    }
    return AdminStatusPill.sky('Pass ${w.passDaysRemaining}d');
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final all = svc.workers;
    final q = _search.trim().toLowerCase();

    final kycPendingCount = all.where((w) => w.kycStatus == 'pending').length;
    final verifiedCount = all.where((w) => w.kycStatus == 'verified').length;
    final suspendedCount = all.where((w) => w.isSuspended).length;
    final passExpiredCount = all.where((w) => w.isPassExpired).length;

    final filtered = all.where((w) {
      if (_segment == 1 && w.kycStatus != 'pending') return false;
      if (_segment == 2 && w.kycStatus != 'verified') return false;
      if (_segment == 3 && !w.isSuspended) return false;
      if (_segment == 4 && !w.isPassExpired) return false;
      if (q.isEmpty) return true;
      return w.fullName.toLowerCase().contains(q) ||
          w.phone.toLowerCase().contains(q) ||
          w.trade.toLowerCase().contains(q) ||
          w.cnicNumber.toLowerCase().contains(q) ||
          w.id.toLowerCase().contains(q);
    }).toList();

    final banners = buildSectionErrorBanners(svc, {
      'worker_profiles': 'Technicians',
      'admin_notes': 'Notes',
    });

    return Column(
      children: [
        _TabSegmentHeader(
          labels: [
            'All (${all.length})',
            'KYC Pending ($kycPendingCount)',
            'Verified ($verifiedCount)',
            'Suspended ($suspendedCount)',
            'Pass Expired ($passExpiredCount)',
          ],
          selectedIndex: _segment,
          onChanged: (i) => setState(() => _segment = i),
          searchHint: 'Search Ustad name, phone, trade, or CNIC...',
          onSearchChanged: (v) => setState(() => _search = v),
        ),
        ...banners,
        Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AdminPalette.orangeSoft,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AdminPalette.orangeBorder),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                size: 18,
                color: AdminPalette.orangeDark,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${filtered.length} technician${filtered.length == 1 ? '' : 's'} shown · Manual in-person onboarding (D-007)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AdminPalette.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AdminPalette.orange,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 42),
                ),
                onPressed: _busy ? null : _openRegisterTechnicianDialog,
                icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                label: const Text(
                  'Register New Technician',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: svc.refreshSnapshot,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (filtered.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.engineering_outlined,
                    title: 'No technicians match this filter',
                    subtitle: 'Switch segments or clear the search filter.',
                  )
                else
                  ...filtered.map((w) {
                    final revealed = _revealedCnicIds.contains(w.id);
                    final showPhotos = w.kycStatus == 'pending' ||
                        w.kycFrontUrl != null ||
                        w.kycBackUrl != null ||
                        w.kycSelfieUrl != null;
                    final notesCount = svc.adminNotes
                        .where((n) => n.entityType == 'worker' && n.entityId == w.id)
                        .length;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        w.fullName,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${AdminConfig.tradeLabel(w.trade)} • ${w.phone} • ${w.neighborhoodId}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AdminPalette.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    _kycPill(w.kycStatus),
                                    _passPill(w),
                                    if (w.isSuspended)
                                      AdminStatusPill.rose('Suspended')
                                    else if (w.isOnline)
                                      AdminStatusPill.emerald('Online')
                                    else
                                      AdminStatusPill.neutral('Offline'),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 14,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Rate: ${formatPkr(w.startingRatePkr)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Rating: ${w.rating.toStringAsFixed(1)} (${w.reviewCount})',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                                Text(
                                  'Jobs: ${w.completedJobs}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    final willReveal =
                                        !revealed && w.cnicNumber.isNotEmpty;
                                    setState(() {
                                      if (revealed) {
                                        _revealedCnicIds.remove(w.id);
                                      } else {
                                        _revealedCnicIds.add(w.id);
                                      }
                                    });
                                    if (willReveal) {
                                      AdminSupabaseService.instance
                                          .logCnicReveal(w.id);
                                    }
                                  },
                                  child: Text(
                                    'CNIC: ${w.cnicNumber.isEmpty ? 'Not submitted' : (revealed ? w.cnicNumber : maskCnic(w.cnicNumber))} ${w.cnicNumber.isEmpty ? '' : (revealed ? '(Hide)' : '(Reveal)')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: AdminPalette.sky,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (w.isSuspended &&
                                (w.suspensionReason?.isNotEmpty ?? false)) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Suspension reason: ${w.suspensionReason}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.rose,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (w.kycStatus == 'rejected' &&
                                (w.kycRejectionReason?.isNotEmpty ?? false)) ...[
                              const SizedBox(height: 6),
                              Text(
                                'KYC rejection reason: ${w.kycRejectionReason}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.rose,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (showPhotos) ...[
                              const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: StoragePhotoTile(
                                        label: 'CNIC Front',
                                        rawUrl: w.kycFrontUrl,
                                        defaultBucket: 'kyc-documents',
                                        onOpened: () => AdminSupabaseService
                                            .instance
                                            .logKycMediaView(
                                          w.id,
                                          const ['kyc_front'],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: StoragePhotoTile(
                                        label: 'CNIC Back',
                                        rawUrl: w.kycBackUrl,
                                        defaultBucket: 'kyc-documents',
                                        onOpened: () => AdminSupabaseService
                                            .instance
                                            .logKycMediaView(
                                          w.id,
                                          const ['kyc_back'],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: StoragePhotoTile(
                                        label: 'Live Selfie',
                                        rawUrl: w.kycSelfieUrl,
                                        defaultBucket: 'kyc-documents',
                                        onOpened: () => AdminSupabaseService
                                            .instance
                                            .logKycMediaView(
                                          w.id,
                                          const ['kyc_selfie'],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (w.kycStatus != 'verified')
                                  ElevatedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _confirmKyc(w, approve: true),
                                    icon: const Icon(Icons.verified_outlined, size: 16),
                                    label: const Text('Approve KYC'),
                                  ),
                                if (w.kycStatus == 'pending')
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _confirmKyc(w, approve: false),
                                    icon: const Icon(
                                      Icons.cancel_outlined,
                                      size: 16,
                                      color: AdminPalette.rose,
                                    ),
                                    label: const Text(
                                      'Reject KYC',
                                      style: TextStyle(color: AdminPalette.rose),
                                    ),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: _busy ? null : () => _confirmSuspend(w),
                                  icon: Icon(
                                    w.isSuspended
                                        ? Icons.lock_open_outlined
                                        : Icons.block_outlined,
                                    size: 16,
                                    color: w.isSuspended
                                        ? AdminPalette.emerald
                                        : AdminPalette.rose,
                                  ),
                                  label: Text(
                                    w.isSuspended ? 'Unsuspend' : 'Suspend',
                                    style: TextStyle(
                                      color: w.isSuspended
                                          ? AdminPalette.emerald
                                          : AdminPalette.rose,
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      _busy ? null : () => _openEditTradeRateDialog(w),
                                  icon: const Icon(Icons.tune, size: 16),
                                  label: const Text('Trade / Rate'),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      _busy ? null : () => _openExtendPassDialog(w),
                                  icon: const Icon(Icons.card_membership, size: 16),
                                  label: const Text('Extend Pass'),
                                ),
                                OutlinedButton.icon(
                                  onPressed:
                                      _busy ? null : () => _confirmOnlineToggle(w),
                                  icon: Icon(
                                    w.isOnline
                                        ? Icons.power_settings_new
                                        : Icons.sensors,
                                    size: 16,
                                  ),
                                  label: Text(w.isOnline ? 'Force Offline' : 'Set Online'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _openNotesDialog(
                                    context: context,
                                    entityType: 'worker',
                                    entityId: w.id,
                                    entityTitle: w.fullName,
                                  ),
                                  icon: const Icon(Icons.sticky_note_2_outlined, size: 16),
                                  label: Text('Notes ($notesCount)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 3. CUSTOMERS
// =============================================================================

class AdminCustomersTab extends StatefulWidget {
  final int initialSegment;
  final String externalSearch;

  const AdminCustomersTab({
    super.key,
    this.initialSegment = 0,
    this.externalSearch = '',
  });

  @override
  State<AdminCustomersTab> createState() => _AdminCustomersTabState();
}

class _AdminCustomersTabState extends State<AdminCustomersTab> {
  late int _segment;
  String _search = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 2);
    _search = widget.externalSearch;
  }

  @override
  void didUpdateWidget(covariant AdminCustomersTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      setState(() => _segment = widget.initialSegment.clamp(0, 2));
    }
    if (oldWidget.externalSearch != widget.externalSearch) {
      setState(() => _search = widget.externalSearch);
    }
  }

  Future<void> _toggleBlock(AdminUserAccount customer) async {
    final nextBlocked = !customer.isBlocked;
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: nextBlocked
          ? 'Block Customer • ${customer.fullName}'
          : 'Unblock Customer • ${customer.fullName}',
      message: nextBlocked
          ? 'Blocked customers cannot post new job requests in the Customer app.'
          : 'Allow this customer to post new job requests again.',
      confirmLabel: nextBlocked ? 'Block Customer' : 'Unblock Customer',
      destructive: nextBlocked,
      showReasonField: true,
      requireReason: nextBlocked,
      reasonLabel: nextBlocked ? 'Block reason' : 'Unblock note',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.setCustomerBlock(
      customerId: customer.id,
      blocked: nextBlocked,
      reason: confirm!.reason.isEmpty ? null : confirm.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  void _openCustomerJobsDialog(
    AdminUserAccount customer,
    List<AdminJob> jobs,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AdminPalette.card,
        title: Text(
          'Jobs • ${customer.fullName}',
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        content: SizedBox(
          width: 460,
          child: jobs.isEmpty
              ? Text(
                  'This customer has not posted any jobs yet.',
                  style: TextStyle(fontSize: 12, color: AdminPalette.mutedInk),
                )
              : SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: jobs
                        .map(
                          (j) => Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AdminPalette.canvas,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AdminPalette.hairline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        j.titleEn,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    AdminStatusPill.neutral(j.status),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${AdminConfig.tradeLabel(j.trade)} • ${formatPkr(j.effectivePricePkr)} • ${formatShortDate(j.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final all = svc.customers;
    final q = _search.trim().toLowerCase();

    final activeCount = all.where((c) => !c.isBlocked).length;
    final blockedCount = all.where((c) => c.isBlocked).length;

    final filtered = all.where((c) {
      if (_segment == 1 && c.isBlocked) return false;
      if (_segment == 2 && !c.isBlocked) return false;
      if (q.isEmpty) return true;
      return c.fullName.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.id.toLowerCase().contains(q);
    }).toList();

    final banners = buildSectionErrorBanners(svc, {
      'profiles': 'Customers',
      'job_requests': 'Jobs',
      'admin_notes': 'Notes',
    });

    return Column(
      children: [
        _TabSegmentHeader(
          labels: [
            'All (${all.length})',
            'Active ($activeCount)',
            'Blocked ($blockedCount)',
          ],
          selectedIndex: _segment,
          onChanged: (i) => setState(() => _segment = i),
          searchHint: 'Search customer name, phone, or ID...',
          onSearchChanged: (v) => setState(() => _search = v),
        ),
        ...banners,
        Expanded(
          child: RefreshIndicator(
            onRefresh: svc.refreshSnapshot,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (filtered.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.people_outline,
                    title: 'No customers match this filter',
                    subtitle: 'Only role=customer profiles appear here.',
                  )
                else
                  ...filtered.map((c) {
                    final customerJobs = svc.jobs
                        .where((j) => j.customerId == c.id)
                        .toList();
                    final totalSpend = customerJobs
                        .where((j) => j.status == 'completed')
                        .fold<int>(0, (sum, j) => sum + j.effectivePricePkr);
                    final notesCount = svc.adminNotes
                        .where((n) => n.entityType == 'customer' && n.entityId == c.id)
                        .length;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        c.fullName,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${c.phone.isEmpty ? 'No phone' : c.phone} • Language: ${c.preferredLanguage.toUpperCase()}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AdminPalette.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                c.isBlocked
                                    ? AdminStatusPill.rose('Blocked')
                                    : AdminStatusPill.emerald('Active'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 14,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Jobs: ${customerJobs.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Completed Spend: ${formatPkr(totalSpend)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                                Text(
                                  'Joined: ${formatShortDate(c.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                            if (c.isBlocked &&
                                (c.blockedReason?.isNotEmpty ?? false)) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Block reason: ${c.blockedReason}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.rose,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () =>
                                      _openCustomerJobsDialog(c, customerJobs),
                                  icon: const Icon(Icons.work_outline, size: 16),
                                  label: Text('Jobs (${customerJobs.length})'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: _busy ? null : () => _toggleBlock(c),
                                  icon: Icon(
                                    c.isBlocked
                                        ? Icons.lock_open_outlined
                                        : Icons.block_outlined,
                                    size: 16,
                                    color: c.isBlocked
                                        ? AdminPalette.emerald
                                        : AdminPalette.rose,
                                  ),
                                  label: Text(
                                    c.isBlocked ? 'Unblock' : 'Block',
                                    style: TextStyle(
                                      color: c.isBlocked
                                          ? AdminPalette.emerald
                                          : AdminPalette.rose,
                                    ),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _openNotesDialog(
                                    context: context,
                                    entityType: 'customer',
                                    entityId: c.id,
                                    entityTitle: c.fullName,
                                  ),
                                  icon: const Icon(Icons.sticky_note_2_outlined, size: 16),
                                  label: Text('Notes ($notesCount)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 4. JOBS
// =============================================================================

class AdminJobsTab extends StatefulWidget {
  final int initialSegment;
  final String externalSearch;

  const AdminJobsTab({
    super.key,
    this.initialSegment = 0,
    this.externalSearch = '',
  });

  @override
  State<AdminJobsTab> createState() => _AdminJobsTabState();
}

class _AdminJobsTabState extends State<AdminJobsTab> {
  late int _segment;
  String _search = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 3);
    _search = widget.externalSearch;
  }

  @override
  void didUpdateWidget(covariant AdminJobsTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      setState(() => _segment = widget.initialSegment.clamp(0, 3));
    }
    if (oldWidget.externalSearch != widget.externalSearch) {
      setState(() => _search = widget.externalSearch);
    }
  }

  Future<void> _reassignJob(AdminJob job) async {
    final eligible = AdminSupabaseService.instance.workers
        .where((w) => w.kycStatus == 'verified' && !w.isSuspended)
        .toList();
    if (eligible.isEmpty) {
      showAdminFeedback(
        context,
        const AdminActionResult(
          ok: false,
          error: 'No verified, non-suspended technicians available.',
        ),
      );
      return;
    }

    String chosenId = job.assignedWorkerId != null &&
            eligible.any((w) => w.id == job.assignedWorkerId)
        ? job.assignedWorkerId!
        : eligible.first.id;
    final reasonCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: AdminPalette.card,
          title: Text(
            'Reassign Job • ${job.titleEn}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: chosenId,
                  decoration: const InputDecoration(labelText: 'Technician'),
                  items: eligible
                      .map(
                        (w) => DropdownMenuItem(
                          value: w.id,
                          child: Text(
                            '${w.fullName} (${AdminConfig.tradeLabel(w.trade)})',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => chosenId = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reason (optional)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Reassign'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.overrideJob(
      jobId: job.id,
      action: 'reassign',
      workerId: chosenId,
      reason: reasonCtrl.text.trim().isEmpty
          ? 'Admin dispatch reassignment'
          : reasonCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  Future<void> _confirmJobOverride(
    AdminJob job, {
    required String action,
    required String title,
    required String message,
    required String confirmLabel,
    required bool destructive,
    required bool requireReason,
  }) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: title,
      message: message,
      confirmLabel: confirmLabel,
      destructive: destructive,
      showReasonField: true,
      requireReason: requireReason,
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.overrideJob(
      jobId: job.id,
      action: action,
      reason: confirm!.reason.isEmpty ? null : confirm.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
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

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final all = svc.jobs;
    final q = _search.trim().toLowerCase();

    final openCount = all.where((j) => j.status == 'open').length;
    final activeCount = all.where((j) => j.isActive).length;
    final completedCount = all.where((j) => j.status == 'completed').length;
    final cancelledCount = all.where((j) => j.status == 'cancelled').length;

    final workerLookup = {for (final w in svc.workers) w.id: w};

    final filtered = all.where((j) {
      if (_segment == 0 && j.status != 'open') return false;
      if (_segment == 1 && !j.isActive) return false;
      if (_segment == 2 && j.status != 'completed') return false;
      if (_segment == 3 && j.status != 'cancelled') return false;
      if (q.isEmpty) return true;
      final assignedName = workerLookup[j.assignedWorkerId]?.fullName ?? '';
      return j.titleEn.toLowerCase().contains(q) ||
          j.customerName.toLowerCase().contains(q) ||
          j.customerPhone.toLowerCase().contains(q) ||
          assignedName.toLowerCase().contains(q) ||
          j.trade.toLowerCase().contains(q) ||
          j.id.toLowerCase().contains(q);
    }).toList()
      ..sort((a, b) {
        final aAlert = a.status == 'open' && a.zeroOnlineFlagged ? 1 : 0;
        final bAlert = b.status == 'open' && b.zeroOnlineFlagged ? 1 : 0;
        if (aAlert != bAlert) return bAlert.compareTo(aAlert);
        return b.createdAt.compareTo(a.createdAt);
      });

    final banners = buildSectionErrorBanners(svc, {
      'job_requests': 'Jobs',
      'job_bids': 'Bids',
      'worker_profiles': 'Technicians',
      'admin_notes': 'Notes',
    });

    return Column(
      children: [
        _TabSegmentHeader(
          labels: [
            'Open ($openCount)',
            'Active ($activeCount)',
            'Completed ($completedCount)',
            'Cancelled ($cancelledCount)',
          ],
          selectedIndex: _segment,
          onChanged: (i) => setState(() => _segment = i),
          searchHint: 'Search job title, customer, technician, trade, or ID...',
          onSearchChanged: (v) => setState(() => _search = v),
        ),
        ...banners,
        Expanded(
          child: RefreshIndicator(
            onRefresh: svc.refreshSnapshot,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (filtered.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.work_history_outlined,
                    title: 'No jobs in this status',
                    subtitle: 'Jobs matching this segment will appear here.',
                  )
                else
                  ...filtered.map((j) {
                    final assigned = workerLookup[j.assignedWorkerId];
                    final bids = svc.bids.where((b) => b.jobId == j.id).toList();
                    final ageHours =
                        DateTime.now().difference(j.createdAt).inHours;
                    final isStale = j.status == 'open' && ageHours >= 24;
                    final notesCount = svc.adminNotes
                        .where((n) => n.entityType == 'job' && n.entityId == j.id)
                        .length;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (j.status == 'open' &&
                                          j.zeroOnlineFlagged) ...[
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 4),
                                          child: AdminStatusPill.rose(
                                            'ZERO ONLINE ALERT',
                                          ),
                                        ),
                                      ],
                                      Text(
                                        j.titleEn,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${AdminConfig.tradeLabel(j.trade)} • ${j.neighborhoodId} • ${formatPkr(j.effectivePricePkr)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AdminPalette.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    _jobStatusPill(j.status),
                                    if (isStale)
                                      AdminStatusPill.rose('Stale ${ageHours}h'),
                                    if ((j.startPin?.isNotEmpty ?? false))
                                      AdminStatusPill.neutral(
                                        'PIN: ${j.startPin}',
                                      ),
                                  ],
                                ),
                              ],
                            ),
                            if (j.description.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                j.description,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminPalette.mutedInk,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 14,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Customer: ${j.customerName} (${j.customerPhone})',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Technician: ${assigned != null ? '${assigned.fullName} (${assigned.phone})' : 'Unassigned'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Created: ${formatShortDate(j.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                            if (j.status == 'cancelled' &&
                                (j.cancelledReason?.isNotEmpty ?? false)) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Cancellation reason: ${j.cancelledReason}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.rose,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (bids.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AdminPalette.canvas,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: AdminPalette.hairline,
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Bids (${bids.length})',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    ...bids.map(
                                      (b) => Padding(
                                        padding: const EdgeInsets.only(top: 3),
                                        child: Text(
                                          '• ${b.workerName}: ${formatPkr(b.amountPkr)} (${b.etaMinutes}m) — ${b.status}${b.note.isNotEmpty ? ' "${b.note}"' : ''}',
                                          style: const TextStyle(fontSize: 11),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (j.status == 'open' || j.isActive)
                                  OutlinedButton.icon(
                                    onPressed:
                                        _busy ? null : () => _reassignJob(j),
                                    icon: const Icon(Icons.swap_horiz, size: 16),
                                    label: const Text('Reassign'),
                                  ),
                                if (j.isActive)
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _confirmJobOverride(
                                              j,
                                              action: 'force_complete',
                                              title: 'Force Complete Job',
                                              message:
                                                  'Mark "${j.titleEn}" as completed?',
                                              confirmLabel: 'Mark Completed',
                                              destructive: false,
                                              requireReason: false,
                                            ),
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 16,
                                      color: AdminPalette.emerald,
                                    ),
                                    label: const Text('Force Complete'),
                                  ),
                                if (j.status == 'open' || j.isActive)
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _confirmJobOverride(
                                              j,
                                              action: 'cancel',
                                              title: 'Cancel Job',
                                              message:
                                                  'Cancel "${j.titleEn}" and record the reason in audit logs.',
                                              confirmLabel: 'Cancel Job',
                                              destructive: true,
                                              requireReason: true,
                                            ),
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
                                  onPressed: () => _openNotesDialog(
                                    context: context,
                                    entityType: 'job',
                                    entityId: j.id,
                                    entityTitle: j.titleEn,
                                  ),
                                  icon: const Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 16,
                                  ),
                                  label: Text('Notes ($notesCount)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 5. PASSES & PAYMENTS
// =============================================================================

class AdminPassesTab extends StatefulWidget {
  final int initialSegment;
  final String externalSearch;

  const AdminPassesTab({
    super.key,
    this.initialSegment = 0,
    this.externalSearch = '',
  });

  @override
  State<AdminPassesTab> createState() => _AdminPassesTabState();
}

class _AdminPassesTabState extends State<AdminPassesTab> {
  late int _segment;
  String _search = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 4);
    _search = widget.externalSearch;
  }

  @override
  void didUpdateWidget(covariant AdminPassesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      setState(() => _segment = widget.initialSegment.clamp(0, 4));
    }
    if (oldWidget.externalSearch != widget.externalSearch) {
      setState(() => _search = widget.externalSearch);
    }
  }

  Future<void> _reviewTx(AdminPassTx tx, {required bool approve}) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: approve
          ? 'Approve Pass Payment • ${tx.workerName}'
          : 'Reject Pass Payment • ${tx.workerName}',
      message: approve
          ? 'Approve ${formatPkr(tx.amountPkr)} (${tx.planDays}d) Ref ${tx.referenceCode} and extend technician pass?'
          : 'Reject Ref ${tx.referenceCode}. Technician pass will not be extended.',
      confirmLabel: approve ? 'Approve & Extend Pass' : 'Reject Payment',
      destructive: !approve,
      showReasonField: true,
      requireReason: !approve,
      reasonLabel: approve ? 'Verification note (optional)' : 'Rejection reason',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.verifyPassTx(
      txId: tx.id,
      approve: approve,
      note: confirm!.reason.isEmpty ? null : confirm.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  Future<void> _extendWorker(AdminWorker w) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: 'Extend Pass (+7 days) • ${w.fullName}',
      message: w.passExpiresAt != null
          ? 'Current pass expiry: ${formatShortDate(w.passExpiresAt!)}. Grant +7 days?'
          : 'No active pass. Grant +7 days from now?',
      confirmLabel: 'Grant +7 Days',
      showReasonField: true,
      requireReason: true,
      reasonLabel: 'Extension reason',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.extendWorkerPass(
      workerId: w.id,
      days: 7,
      reason: confirm!.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final txs = svc.passTransactions;
    final workers = svc.workers;
    final q = _search.trim().toLowerCase();

    final pendingTxs = txs.where((p) => p.status == 'pending').toList();
    final verifiedTxs = txs.where((p) => p.status == 'verified').toList();
    final rejectedTxs = txs.where((p) => p.status == 'rejected').toList();
    final expiringWorkers =
        workers.where((w) => w.isPassExpiringSoon).toList();
    final expiredWorkers = workers.where((w) => w.isPassExpired).toList();

    final banners = buildSectionErrorBanners(svc, {
      'pass_transactions': 'Pass Transactions',
      'worker_profiles': 'Technicians',
      'admin_notes': 'Notes',
    });

    final bool showingWorkers = _segment == 3 || _segment == 4;

    final filteredTxs = (_segment == 0
            ? pendingTxs
            : _segment == 1
                ? verifiedTxs
                : rejectedTxs)
        .where((p) {
      if (q.isEmpty) return true;
      return p.workerName.toLowerCase().contains(q) ||
          p.referenceCode.toLowerCase().contains(q) ||
          p.provider.toLowerCase().contains(q) ||
          p.walletPhone.toLowerCase().contains(q);
    }).toList();

    final filteredWorkers =
        (_segment == 3 ? expiringWorkers : expiredWorkers).where((w) {
      if (q.isEmpty) return true;
      return w.fullName.toLowerCase().contains(q) ||
          w.phone.toLowerCase().contains(q) ||
          w.trade.toLowerCase().contains(q);
    }).toList();

    return Column(
      children: [
        _TabSegmentHeader(
          labels: [
            'Pending (${pendingTxs.length})',
            'Verified (${verifiedTxs.length})',
            'Rejected (${rejectedTxs.length})',
            'Expiring Soon (${expiringWorkers.length})',
            'Expired (${expiredWorkers.length})',
          ],
          selectedIndex: _segment,
          onChanged: (i) => setState(() => _segment = i),
          searchHint: showingWorkers
              ? 'Search technician name, phone, or trade...'
              : 'Search technician, reference_code, wallet, or method...',
          onSearchChanged: (v) => setState(() => _search = v),
        ),
        ...banners,
        Expanded(
          child: RefreshIndicator(
            onRefresh: svc.refreshSnapshot,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (!showingWorkers && filteredTxs.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.payments_outlined,
                    title: 'No pass transactions in this queue',
                    subtitle: 'New receipt submissions will appear here.',
                  )
                else if (showingWorkers && filteredWorkers.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.card_membership_outlined,
                    title: 'No technicians in this pass state',
                    subtitle: 'All technician passes are in good standing.',
                  )
                else if (!showingWorkers)
                  ...filteredTxs.map((tx) {
                    final notesCount = svc.adminNotes
                        .where((n) => n.entityType == 'payment' && n.entityId == tx.id)
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tx.workerName,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${formatPkr(tx.amountPkr)} • ${tx.planDays} Days • ${tx.provider}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: AdminPalette.emerald,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                tx.status == 'verified'
                                    ? AdminStatusPill.emerald('Verified')
                                    : tx.status == 'rejected'
                                        ? AdminStatusPill.rose('Rejected')
                                        : AdminStatusPill.orange('Pending'),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 14,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Ref: ${tx.referenceCode.isEmpty ? 'N/A' : tx.referenceCode}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (tx.walletPhone.isNotEmpty)
                                  Text(
                                    'Wallet: ${tx.walletPhone}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AdminPalette.mutedInk,
                                    ),
                                  ),
                                Text(
                                  'Current expiry: ${tx.workerPassExpiresAt != null ? formatShortDate(tx.workerPassExpiresAt!) : 'None'}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                                Text(
                                  'Submitted: ${formatShortDate(tx.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AdminPalette.mutedInk,
                                  ),
                                ),
                              ],
                            ),
                            if (tx.note?.isNotEmpty ?? false) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Admin note: ${tx.note}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.mutedInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            if (tx.proofUrl != null && tx.proofUrl!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                width: 180,
                                child: StoragePhotoTile(
                                  label: 'Payment Receipt',
                                  rawUrl: tx.proofUrl,
                                  defaultBucket: 'job-media',
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (tx.status == 'pending') ...[
                                  ElevatedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _reviewTx(tx, approve: true),
                                    icon: const Icon(Icons.check, size: 16),
                                    label: const Text('Approve & Extend'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _reviewTx(tx, approve: false),
                                    icon: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: AdminPalette.rose,
                                    ),
                                    label: const Text(
                                      'Reject',
                                      style: TextStyle(color: AdminPalette.rose),
                                    ),
                                  ),
                                ],
                                OutlinedButton.icon(
                                  onPressed: () => _openNotesDialog(
                                    context: context,
                                    entityType: 'payment',
                                    entityId: tx.id,
                                    entityTitle: tx.referenceCode.isEmpty
                                        ? tx.workerName
                                        : tx.referenceCode,
                                  ),
                                  icon: const Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 16,
                                  ),
                                  label: Text('Notes ($notesCount)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  })
                else
                  ...filteredWorkers.map(
                    (w) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    w.fullName,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${AdminConfig.tradeLabel(w.trade)} • ${w.phone}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: AdminPalette.mutedInk,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    w.passExpiresAt != null
                                        ? 'Expiry: ${formatShortDate(w.passExpiresAt!)}'
                                        : 'No pass expiry set',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: w.isPassExpired
                                          ? AdminPalette.rose
                                          : AdminPalette.amber,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: _busy ? null : () => _extendWorker(w),
                              icon: const Icon(Icons.add_circle_outline, size: 16),
                              label: const Text('+7 Days'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// =============================================================================
// 6. REVIEWS & SOS
// =============================================================================

class AdminReviewsSosTab extends StatefulWidget {
  final int initialSegment;
  final String externalSearch;

  const AdminReviewsSosTab({
    super.key,
    this.initialSegment = 0,
    this.externalSearch = '',
  });

  @override
  State<AdminReviewsSosTab> createState() => _AdminReviewsSosTabState();
}

class _AdminReviewsSosTabState extends State<AdminReviewsSosTab> {
  late int _segment;
  String _search = '';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _segment = widget.initialSegment.clamp(0, 1);
    _search = widget.externalSearch;
  }

  @override
  void didUpdateWidget(covariant AdminReviewsSosTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialSegment != widget.initialSegment) {
      setState(() => _segment = widget.initialSegment.clamp(0, 1));
    }
    if (oldWidget.externalSearch != widget.externalSearch) {
      setState(() => _search = widget.externalSearch);
    }
  }

  Future<void> _moderateReview(
    AdminReview r, {
    required String status,
  }) async {
    final bool isHide = status == 'hidden';
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: isHide ? 'Hide Review' : 'Approve Review',
      message: isHide
          ? 'Hide this ${r.rating}★ review from public technician profiles?'
          : 'Approve this ${r.rating}★ review for public visibility?',
      confirmLabel: isHide ? 'Hide Review' : 'Approve Review',
      destructive: isHide,
      showReasonField: true,
      requireReason: isHide,
      reasonLabel: isHide ? 'Hide reason' : 'Approval note (optional)',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.moderateReview(
      reviewId: r.id,
      status: status,
      reason: confirm!.reason.isEmpty ? null : confirm.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  Future<void> _deleteReview(AdminReview r) async {
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: 'Delete Review',
      message:
          'Permanently delete this ${r.rating}★ review by ${r.customerName} and recalculate technician rating?',
      confirmLabel: 'Delete Review',
      destructive: true,
      showReasonField: true,
      requireReason: true,
      reasonLabel: 'Deletion reason',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.deleteReview(
      reviewId: r.id,
      reason: confirm!.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  Future<void> _updateTicket(
    AdminSupportTicket t, {
    required String nextStatus,
  }) async {
    final isResolve = nextStatus == 'resolved';
    final confirm = await showAdminConfirmDialog(
      context: context,
      title: isResolve
          ? 'Resolve Ticket • ${t.subject}'
          : 'Investigate Ticket • ${t.subject}',
      message: isResolve
          ? 'Mark ticket as resolved and save the resolution note.'
          : 'Move ticket to Investigating status.',
      confirmLabel: isResolve ? 'Mark Resolved' : 'Start Investigation',
      showReasonField: true,
      requireReason: isResolve,
      reasonLabel: 'Resolution note',
      initialReason: t.resolutionNote ?? '',
    );
    if (confirm?.confirmed != true || !mounted) return;
    setState(() => _busy = true);
    final res = await AdminSupabaseService.instance.resolveTicket(
      ticketId: t.id,
      status: nextStatus,
      adminNote: confirm!.reason,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    showAdminFeedback(context, res);
  }

  AdminStatusPill _reviewPill(String status) {
    switch (status) {
      case 'approved':
        return AdminStatusPill.emerald('Approved');
      case 'hidden':
        return AdminStatusPill.amber('Hidden');
      case 'deleted':
        return AdminStatusPill.rose('Deleted');
      default:
        return AdminStatusPill.sky('Pending');
    }
  }

  AdminStatusPill _ticketPill(String status) {
    switch (status) {
      case 'resolved':
        return AdminStatusPill.emerald('Resolved');
      case 'investigating':
        return AdminStatusPill.sky('Investigating');
      default:
        return AdminStatusPill.rose('Open');
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = AdminSupabaseService.instance;
    final q = _search.trim().toLowerCase();
    final workerLookup = {for (final w in svc.workers) w.id: w};

    final openTicketsCount =
        svc.supportTickets.where((t) => t.status != 'resolved').length;

    final filteredReviews = svc.reviews.where((r) {
      if (q.isEmpty) return true;
      final workerName = workerLookup[r.workerId]?.fullName ?? '';
      return r.customerName.toLowerCase().contains(q) ||
          r.comment.toLowerCase().contains(q) ||
          workerName.toLowerCase().contains(q);
    }).toList();

    final sortedTickets = [...svc.supportTickets]..sort((a, b) {
        final aOpen = a.status != 'resolved' ? 0 : 1;
        final bOpen = b.status != 'resolved' ? 0 : 1;
        if (aOpen != bOpen) return aOpen.compareTo(bOpen);
        return b.createdAt.compareTo(a.createdAt);
      });

    final filteredTickets = sortedTickets.where((t) {
      if (q.isEmpty) return true;
      return t.subject.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q) ||
          t.reporterName.toLowerCase().contains(q) ||
          t.category.toLowerCase().contains(q);
    }).toList();

    final banners = buildSectionErrorBanners(svc, {
      'reviews': 'Reviews',
      'support_tickets': 'Support & SOS',
      'admin_notes': 'Notes',
    });

    return Column(
      children: [
        _TabSegmentHeader(
          labels: [
            'Reviews (${svc.reviews.length})',
            'SOS & Support ($openTicketsCount open)',
          ],
          selectedIndex: _segment,
          onChanged: (i) => setState(() => _segment = i),
          searchHint: _segment == 0
              ? 'Search review customer, technician, or comment...'
              : 'Search SOS subject, reporter, or category...',
          onSearchChanged: (v) => setState(() => _search = v),
        ),
        ...banners,
        Expanded(
          child: RefreshIndicator(
            onRefresh: svc.refreshSnapshot,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_segment == 0 && filteredReviews.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.reviews_outlined,
                    title: 'No reviews found',
                    subtitle: 'Customer reviews will appear here.',
                  )
                else if (_segment == 1 && filteredTickets.isEmpty)
                  const _EmptyQueueState(
                    icon: Icons.support_agent_outlined,
                    title: 'No support or SOS tickets',
                    subtitle: 'Disputes and SOS alerts will appear here.',
                  )
                else if (_segment == 0)
                  ...filteredReviews.map((r) {
                    final workerName =
                        workerLookup[r.workerId]?.fullName ?? r.workerId;
                    final notesCount = svc.adminNotes
                        .where((n) => n.entityType == 'review' && n.entityId == r.id)
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${'★' * r.rating}${'☆' * (5 - r.rating)} • ${r.customerName} → $workerName',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                _reviewPill(r.moderationStatus),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              r.comment.isEmpty ? '(No written comment)' : r.comment,
                              style: const TextStyle(fontSize: 13),
                            ),
                            if (r.moderationReason?.isNotEmpty ?? false) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Moderation reason: ${r.moderationReason}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.mutedInk,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Text(
                              formatShortDate(r.createdAt),
                              style: TextStyle(
                                fontSize: 11,
                                color: AdminPalette.mutedInk,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (r.moderationStatus != 'approved')
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _moderateReview(
                                              r,
                                              status: 'approved',
                                            ),
                                    icon: const Icon(
                                      Icons.check_circle_outline,
                                      size: 16,
                                      color: AdminPalette.emerald,
                                    ),
                                    label: const Text('Approve'),
                                  ),
                                if (r.moderationStatus != 'hidden')
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _moderateReview(
                                              r,
                                              status: 'hidden',
                                            ),
                                    icon: const Icon(
                                      Icons.visibility_off_outlined,
                                      size: 16,
                                      color: AdminPalette.amber,
                                    ),
                                    label: const Text('Hide'),
                                  ),
                                OutlinedButton.icon(
                                  onPressed:
                                      _busy ? null : () => _deleteReview(r),
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    size: 16,
                                    color: AdminPalette.rose,
                                  ),
                                  label: const Text(
                                    'Delete',
                                    style: TextStyle(color: AdminPalette.rose),
                                  ),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _openNotesDialog(
                                    context: context,
                                    entityType: 'review',
                                    entityId: r.id,
                                    entityTitle: r.customerName,
                                  ),
                                  icon: const Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 16,
                                  ),
                                  label: Text('Notes ($notesCount)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  })
                else
                  ...filteredTickets.map((t) {
                    final notesCount = svc.adminNotes
                        .where((n) => n.entityType == 'ticket' && n.entityId == t.id)
                        .length;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AdminCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t.subject,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${t.reporterName} (${t.reporterRole}) • ${t.category} • ${formatShortDate(t.createdAt)}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: AdminPalette.mutedInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Wrap(
                                  spacing: 6,
                                  children: [
                                    if (t.priority == 'urgent' ||
                                        t.priority == 'high')
                                      AdminStatusPill.rose(
                                        t.priority.toUpperCase(),
                                      )
                                    else
                                      AdminStatusPill.neutral(t.priority),
                                    _ticketPill(t.status),
                                  ],
                                ),
                              ],
                            ),
                            if (t.description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                t.description,
                                style: const TextStyle(fontSize: 13),
                              ),
                            ],
                            if (t.resolutionNote?.isNotEmpty ?? false) ...[
                              const SizedBox(height: 8),
                              Text(
                                'Resolution note: ${t.resolutionNote}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: AdminPalette.emerald,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (t.status == 'open')
                                  OutlinedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _updateTicket(
                                              t,
                                              nextStatus: 'investigating',
                                            ),
                                    icon: const Icon(
                                      Icons.manage_search,
                                      size: 16,
                                    ),
                                    label: const Text('Investigate'),
                                  ),
                                if (t.status != 'resolved')
                                  ElevatedButton.icon(
                                    onPressed: _busy
                                        ? null
                                        : () => _updateTicket(
                                              t,
                                              nextStatus: 'resolved',
                                            ),
                                    icon: const Icon(Icons.task_alt, size: 16),
                                    label: const Text('Resolve Ticket'),
                                  ),
                                OutlinedButton.icon(
                                  onPressed: () => _openNotesDialog(
                                    context: context,
                                    entityType: 'ticket',
                                    entityId: t.id,
                                    entityTitle: t.subject,
                                  ),
                                  icon: const Icon(
                                    Icons.sticky_note_2_outlined,
                                    size: 16,
                                  ),
                                  label: Text('Notes ($notesCount)'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
