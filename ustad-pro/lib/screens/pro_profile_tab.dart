import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import 'pro_kyc_screen.dart';
import 'pro_money_and_wallet.dart';

class ProProfileTab extends StatefulWidget {
  final ProWorkerProfile worker;
  final List<ProDiagnosticIssue> issues;
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleDark;
  final VoidCallback onRefresh;
  final VoidCallback onSignedOut;

  const ProProfileTab({
    super.key,
    required this.worker,
    required this.issues,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleDark,
    required this.onRefresh,
    required this.onSignedOut,
  });

  @override
  State<ProProfileTab> createState() => _ProProfileTabState();
}

class _ProProfileTabState extends State<ProProfileTab> {
  int _monthlyGoalPkr = 60000;

  @override
  void initState() {
    super.initState();
    _loadGoal();
  }

  Future<void> _loadGoal() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _monthlyGoalPkr = prefs.getInt('pro_monthly_goal_pkr') ?? 60000;
    });
  }

  void _openEditProfileSheet() {
    final nameCtrl = TextEditingController(text: widget.worker.fullName);
    final rateCtrl =
        TextEditingController(text: widget.worker.startingRatePkr.toString());
    final expCtrl =
        TextEditingController(text: widget.worker.experienceYears.toString());
    final bioCtrl = TextEditingController(text: widget.worker.bioEn);
    String trade = widget.worker.trade;
    String zoneId = widget.worker.neighborhoodId;

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Edit Trade, Rate & Bio',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Display Name',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: ProConfig.trades.any((t) => t.id == trade)
                      ? trade
                      : ProConfig.trades.first.id,
                  decoration: const InputDecoration(
                    labelText: 'Trade',
                    border: OutlineInputBorder(),
                  ),
                  items: ProConfig.trades
                      .map(
                        (t) => DropdownMenuItem(
                          value: t.id,
                          child: Text('${t.labelEn} · ${t.labelUr}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => trade = v);
                  },
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: ProConfig.pilotZones.any((z) => z.id == zoneId)
                      ? zoneId
                      : ProConfig.pilotZones.first.id,
                  decoration: const InputDecoration(
                    labelText: 'Pilot Sector',
                    border: OutlineInputBorder(),
                  ),
                  items: ProConfig.pilotZones
                      .map(
                        (z) => DropdownMenuItem(
                          value: z.id,
                          child: Text(z.nameEn),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setSheetState(() => zoneId = v);
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: rateCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Starting Rate (PKR)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: expCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Experience (Yrs)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: bioCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Bio & Tools',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ProTheme.emeraldDark,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () async {
                    final res = await ProSupabaseService.instance
                        .updateAccountSettings(
                      fullName: nameCtrl.text,
                      trade: trade,
                      neighborhoodId: zoneId,
                      startingRatePkr: int.tryParse(rateCtrl.text) ?? 700,
                      experienceYears: int.tryParse(expCtrl.text) ?? 1,
                      bioEn: bioCtrl.text,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    widget.onRefresh();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res.ok
                              ? 'Account profile updated!'
                              : (res.error ?? 'Could not save settings.'),
                        ),
                      ),
                    );
                  },
                  child: const Text('Save Account Changes'),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  void _openDiagnosticsSheet() {
    final w = widget.worker;
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Troubleshooting & Readiness',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w900),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    w.kycStatus == 'verified'
                        ? Icons.verified_user_rounded
                        : Icons.pending_actions_rounded,
                    color: w.kycStatus == 'verified'
                        ? ProTheme.emeraldDark
                        : ProTheme.amber,
                  ),
                  title: Text(
                    w.kycStatus == 'verified'
                        ? 'CNIC & Photo KYC Verified'
                        : 'CNIC KYC: ${w.kycStatus.toUpperCase()}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    w.kycStatus == 'verified'
                        ? 'Approved by UstadPlace Operations.'
                        : 'Complete Photo Check (CNIC & Selfie) to unlock dispatch.',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    w.passDaysLeft > 0
                        ? Icons.card_membership_rounded
                        : Icons.warning_amber_rounded,
                    color: w.passDaysLeft > 0
                        ? ProTheme.emeraldDark
                        : ProTheme.amber,
                  ),
                  title: Text(
                    w.passDaysLeft > 0
                        ? 'Zero-Commission Pass Active (${w.passDaysLeft}d)'
                        : 'Zero-Commission Pass Expired',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    w.passDaysLeft > 0
                        ? '0% platform fee active on all jobs.'
                        : 'Activate Rs. 499 (7d) or Rs. 1,499 (30d) pass.',
                  ),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    w.isOnline ? Icons.sensors_rounded : Icons.power_settings_new_rounded,
                    color: w.isOnline ? ProTheme.emeraldDark : ProTheme.inkMuted,
                  ),
                  title: Text(
                    w.isOnline ? 'Duty Switch is Active ON' : 'Duty Switch is Offline',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    w.isOnline
                        ? 'Visible on customer radar & receiving 10s alerts.'
                        : 'Tap bottom-left DUTY Offline pill whenever ready for jobs.',
                  ),
                ),
                if (w.isSuspended)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.block_rounded, color: ProTheme.crimson),
                    title: const Text(
                      'Account Suspended',
                      style: TextStyle(fontWeight: FontWeight.w800, color: ProTheme.crimson),
                    ),
                    subtitle: Text(w.suspensionReason ?? 'Contact UstadPlace support.'),
                  ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        backgroundColor: ProTheme.emeraldDark),
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openGoalDialog() {
    final ctrl = TextEditingController(text: _monthlyGoalPkr.toString());
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('My Monthly Earning Goal'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Target PKR per month',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final next = int.tryParse(ctrl.text) ?? 60000;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setInt('pro_monthly_goal_pkr', next);
              if (mounted) setState(() => _monthlyGoalPkr = next);
              if (ctx.mounted) Navigator.of(ctx).pop();
            },
            child: const Text('Save Goal'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.worker;
    final tradeMeta = ProConfig.tradeMeta(w.trade);
    final isUrdu = widget.isUrdu;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        // Top Header with Avatar + Name + Invite Button (Yango Pro style)
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: ProTheme.emerald.withValues(alpha: 0.16),
              child: Text(
                w.fullName.isNotEmpty ? w.fullName[0].toUpperCase() : 'U',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: ProTheme.emeraldDark,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isUrdu ? w.fullNameUr : w.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    w.kycStatus == 'verified'
                        ? 'CNIC Verified Partner'
                        : 'KYC ${w.kycStatus.toUpperCase()}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: w.kycStatus == 'verified'
                          ? ProTheme.emeraldDark
                          : ProTheme.amber,
                    ),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: ProTheme.actionBlue,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              onPressed: () {
                launchUrl(
                  Uri.parse(
                    'https://wa.me/?text=Join%20UstadPlace%20Pro%20and%20keep%20100%25%20cash%20earnings%20with%200%25%20commission!',
                  ),
                  mode: LaunchMode.externalApplication,
                );
              },
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
              label: const Text(
                'Invite',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Priority & Rating Dual Cards (Yango Pro style)
        Row(
          children: [
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${w.priorityScore}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const Text(
                            'Priority',
                            style: TextStyle(
                              fontSize: 12,
                              color: ProTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      const Icon(
                        Icons.auto_awesome_rounded,
                        color: ProTheme.emeraldDark,
                        size: 28,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.rating.toStringAsFixed(2),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'Rating (${w.reviewCount})',
                            style: const TextStyle(
                              fontSize: 12,
                              color: ProTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                      const Icon(
                        Icons.star_rounded,
                        color: ProTheme.amber,
                        size: 30,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // My Trade & Toolkit Card (Equivalent to Yango's Vehicle card)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${isUrdu ? tradeMeta.labelUr : tradeMeta.labelEn} · ${w.experienceYears} yrs',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: ProTheme.inkMuted),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'BASE RS. ${w.startingRatePkr}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: ProTheme.emerald.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Icon(
                    Icons.build_circle_rounded,
                    color: ProTheme.emeraldDark,
                    size: 32,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Verification & Actions Menu
        Card(
          child: Column(
            children: [
              ListTile(
                onTap: _openDiagnosticsSheet,
                leading: const Icon(Icons.troubleshoot_rounded),
                title: const Text(
                  'Troubleshooting & Readiness',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.issues.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: ProTheme.crimson,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '${widget.issues.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    const Icon(Icons.chevron_right_rounded),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProKycScreen(
                      worker: w,
                      isUrdu: isUrdu,
                      onSubmitted: widget.onRefresh,
                    ),
                  ),
                ),
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text(
                  'Photo Check (CNIC & Selfie KYC)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              const Divider(height: 1),
              ListTile(
                onTap: _openEditProfileSheet,
                leading: const Icon(Icons.tune_rounded),
                title: const Text(
                  'Edit Trade, Rate & Sector',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              const Divider(height: 1),
              ListTile(
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ProWalletScreen(daysLeft: w.passDaysLeft),
                  ),
                ),
                leading: const Icon(Icons.credit_card_rounded),
                title: const Text(
                  'Payment & Zero-Commission Pass',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
              const Divider(height: 1),
              ListTile(
                onTap: _openGoalDialog,
                leading: const Icon(Icons.flag_rounded),
                title: const Text(
                  'My Monthly Goal',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Target: Rs. $_monthlyGoalPkr / month'),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Settings & Exit Card
        Card(
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(Icons.translate_rounded),
                title: const Text(
                  'Urdu Interface (اردو)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                value: isUrdu,
                onChanged: (_) => widget.onToggleLanguage(),
              ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded),
                title: const Text(
                  'Dark Mode (Night Shift)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                value: widget.isDark,
                onChanged: (_) => widget.onToggleDark(),
              ),
              const Divider(height: 1),
              ListTile(
                onTap: () async {
                  await ProSupabaseService.instance.signOut();
                  widget.onSignedOut();
                },
                leading: const Icon(Icons.logout_rounded, color: ProTheme.crimson),
                title: const Text(
                  'Exit / Sign Out',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ProTheme.crimson,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'App version ${ProConfig.appVersionLabel}',
          style: TextStyle(fontSize: 12, color: ProTheme.inkMuted),
        ),
      ],
    );
  }
}
