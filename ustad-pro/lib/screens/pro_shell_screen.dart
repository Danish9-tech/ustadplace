import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/background_gps_service.dart';
import '../services/pro_push_dispatch_service.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import 'pro_active_job_screen.dart';
import 'pro_chat_screen.dart';
import 'pro_jobs_tab.dart';
import 'pro_kyc_screen.dart';
import 'pro_money_and_wallet.dart';
import 'pro_profile_tab.dart';
import 'pro_radar_tab.dart';

class ProShellScreen extends StatefulWidget {
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleDark;
  final VoidCallback onSignedOut;

  const ProShellScreen({
    super.key,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleDark,
    required this.onSignedOut,
  });

  @override
  State<ProShellScreen> createState() => _ProShellScreenState();
}

class _ProShellScreenState extends State<ProShellScreen> {
  int _tabIndex = 0; // 0: Home, 1: Jobs, 2: Active, 3: Earnings, 4: Profile
  bool _loading = true;
  String? _loadError;
  bool _togglingDuty = false;
  ProWorkerProfile? _worker;
  ProJobItem? _activeJob;
  int _todayEarningsPkr = 0;
  int _todayJobsCount = 0;

  Map<String, dynamic>? _ringAlert;
  StreamSubscription<Map<String, dynamic>>? _pushSub;
  Timer? _heartbeatTimer;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _pushSub = ProPushDispatchService.instance.incomingRingController.stream
        .listen(_triggerIncomingRingBanner);
    // Periodic stale-online heartbeat every 4 minutes (PRO-03)
    _heartbeatTimer = Timer.periodic(const Duration(minutes: 4), (_) {
      if (_worker?.isOnline == true) {
        ProSupabaseService.instance.sendHeartbeat();
      }
    });
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _pushSub?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
    if (mounted) {
      setState(() {
        _loadError = null;
        if (_worker == null) _loading = true;
      });
    }
    try {
      final results = await Future.wait([
        ProSupabaseService.instance.fetchMyWorkerProfile(),
        ProSupabaseService.instance.fetchActiveJob(),
        ProSupabaseService.instance.fetchCompletedJobs(),
      ]);
      if (!mounted) return;
      final profile = results[0] as ProWorkerProfile?;
      final active = results[1] as ProJobItem?;
      final completed = results[2] as List<ProJobItem>;

      final now = DateTime.now();
      final todayList = completed.where((j) {
        final dt = j.completedAt ?? j.createdAt;
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      }).toList();

      setState(() {
        _worker = profile;
        _activeJob = active;
        _todayJobsCount = todayList.length;
        _todayEarningsPkr =
            todayList.fold<int>(0, (sum, j) => sum + (j.offerPricePkr ?? 0));
        _loading = false;
        _loadError = profile == null ? 'Could not load technician profile.' : null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e.toString();
      });
    }
  }

  List<ProDiagnosticIssue> _buildIssues(ProWorkerProfile w) {
    final items = <ProDiagnosticIssue>[];
    if (w.isSuspended) {
      items.add(
        ProDiagnosticIssue(
          id: 'suspended',
          titleEn: 'Account Suspended by Operations',
          titleUr: 'اکاؤنٹ عارضی طور پر معطل ہے',
          detailEn: w.suspensionReason?.isNotEmpty == true
              ? w.suspensionReason!
              : 'Contact UstadPlace Support to review your account.',
          detailUr: 'اکاؤنٹ بحال کرنے کے لیے سپورٹ سے رابطہ کریں۔',
          blocking: true,
        ),
      );
    }
    if (w.kycStatus == 'rejected') {
      items.add(
        const ProDiagnosticIssue(
          id: 'kyc',
          titleEn: 'KYC Rejected — Re-upload CNIC & Selfie',
          titleUr: 'شناختی کارڈ کی تصدیق مسترد — دوبارہ اپلوڈ کریں',
          detailEn: 'Tap to re-submit clear CNIC front/back and selfie.',
          detailUr: 'واضح تصویر دوبارہ اپلوڈ کریں۔',
          blocking: true,
        ),
      );
    } else if (w.kycStatus != 'verified') {
      items.add(
        const ProDiagnosticIssue(
          id: 'kyc',
          titleEn: 'Complete Photo Check (CNIC & Selfie)',
          titleUr: 'شناختی کارڈ اور سیلفی کی تصدیق مکمل کریں',
          detailEn: 'Tap to upload CNIC & unlock verified orders.',
          detailUr: 'آرڈرز حاصل کرنے کے لیے تصدیق مکمل کریں۔',
          blocking: true,
        ),
      );
    }
    if (ProConfig.enablePaidPasses && w.passDaysLeft <= 0) {
      items.add(
        const ProDiagnosticIssue(
          id: 'pass',
          titleEn: 'Zero-Commission Pro Pass Expired',
          titleUr: 'زیرو کمیشن پاس ختم ہو گیا ہے',
          detailEn: 'Renew Rs. 499 (7d) or Rs. 1,499 (30d) to stay featured.',
          detailUr: 'زیرو کمیشن جاری رکھنے کے لیے پاس رینیو کریں۔',
        ),
      );
    }
    return items;
  }

  void _triggerIncomingRingBanner(Map<String, dynamic> data) {
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
    setState(() {
      _ringAlert = data;
    });
  }

  Future<void> _toggleDuty() async {
    final current = _worker;
    if (current == null || _togglingDuty) return;
    final nextOnline = !current.isOnline;

    setState(() {
      _togglingDuty = true;
      _worker = current.copyWith(isOnline: nextOnline);
    });

    double? lat;
    double? lng;
    if (nextOnline) {
      try {
        final pos = await Geolocator.getCurrentPosition()
            .timeout(const Duration(seconds: 3));
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}
    }

    final res = await ProSupabaseService.instance.toggleDuty(
      isOnline: nextOnline,
      lat: lat,
      lng: lng,
    );
    await BackgroundGpsController.instance.setDutyTracking(nextOnline);

    if (res.ok) {
      await _loadDashboardData();
    } else if (mounted) {
      setState(() => _worker = current);
    }

    if (!mounted) return;
    setState(() => _togglingDuty = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 78),
          content: Text(
            res.ok
                ? (nextOnline
                    ? 'Active ON — Receiving nearby repair requests.'
                    : 'Offline — Incoming repair alerts paused.')
                : (res.error ?? 'Could not update duty status.'),
          ),
        ),
      );
  }

  Future<void> _centerGps() async {
    try {
      final pos = await Geolocator.getCurrentPosition();
      await ProSupabaseService.instance.toggleDuty(
        isOnline: _worker?.isOnline ?? false,
        lat: pos.latitude,
        lng: pos.longitude,
      );
      await _loadDashboardData();
    } catch (_) {}
  }

  Future<void> _openJobChat(ProJobItem job) async {
    final customerId = job.customerId ?? 'demo-customer';
    final thread = await ProSupabaseService.instance.getOrCreateChatThread(
      jobId: job.id,
      customerId: customerId,
    );
    if (!mounted || thread == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProChatScreen(
          thread: thread,
          peerName: job.customerName,
          jobTitle: widget.isUrdu ? job.titleUr : job.titleEn,
          onOpenQuote: () => _openQuickBidSheet(job),
        ),
      ),
    );
  }

  void _openQuickBidSheet(ProJobItem job) {
    final baseAmount = job.offerPricePkr ?? _worker?.startingRatePkr ?? 500;
    final laborCtrl = TextEditingController(text: '$baseAmount');
    final partsCtrl = TextEditingController(text: '0');
    final addCtrl = TextEditingController(text: '0');
    final scopeCtrl = TextEditingController();
    final warrantyCtrl = TextEditingController();
    int etaMins = 20;
    String? errorText;

    int parseInt(TextEditingController c) =>
        (int.tryParse(c.text.trim()) ?? 0).clamp(0, 500000);

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final labor = parseInt(laborCtrl);
          final parts = parseInt(partsCtrl);
          final additional = parseInt(addCtrl);
          final totalPkr = labor + parts + additional;

          void addPreset(String target, int amount) {
            setSheetState(() {
              if (target == 'labor') {
                laborCtrl.text = '${parseInt(laborCtrl) + amount}';
              } else {
                partsCtrl.text = '${parseInt(partsCtrl) + amount}';
              }
            });
          }

          return Dialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Send quote',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                widget.isUrdu ? job.titleUr : job.titleEn,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: ProTheme.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Tap to add quick presets
                    const Text(
                      'Tap to add',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: ProTheme.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('Visit fee 500'),
                          onPressed: () => addPreset('labor', 500),
                        ),
                        ActionChip(
                          label: const Text('P-trap 650'),
                          onPressed: () => addPreset('parts', 650),
                        ),
                        ActionChip(
                          label: const Text('Seal kit 200'),
                          onPressed: () => addPreset('parts', 200),
                        ),
                        ActionChip(
                          label: const Text('Pipe 400'),
                          onPressed: () => addPreset('parts', 400),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: laborCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Labor (PKR)',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: partsCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Parts (PKR)',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: addCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setSheetState(() {}),
                            decoration: const InputDecoration(
                              labelText: 'Extra (PKR)',
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: ProTheme.onlineSoftBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: ProTheme.emerald.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'TOTAL',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: ProTheme.brandTeal,
                                  ),
                                ),
                                Text(
                                  'PKR $totalPkr',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w900,
                                    color: ProTheme.brandTeal,
                                    fontFeatures: ProTheme.tabular,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: scopeCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Work Scope (required)',
                        hintText: 'e.g. Replace 32A breaker & test UPS load',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: warrantyCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Warranty (optional)',
                        hintText: 'e.g. 7 days workmanship warranty',
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'I can reach in',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: ProTheme.inkMuted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      children: [
                        (10, '10 min'),
                        (20, '20 min'),
                        (30, '30 min'),
                        (60, '1 hr'),
                      ].map((item) {
                        return ChoiceChip(
                          label: Text(item.$2),
                          selected: etaMins == item.$1,
                          onSelected: (_) =>
                              setSheetState(() => etaMins = item.$1),
                        );
                      }).toList(),
                    ),
                    if (errorText != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        errorText!,
                        style: const TextStyle(
                          color: ProTheme.crimson,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            _openJobChat(job);
                          },
                          icon: const Icon(Icons.mic_none_rounded, size: 16),
                          label: const Text('Chat'),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ProTheme.brandTeal,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                if (scopeCtrl.text.trim().isEmpty) {
                                  setSheetState(() => errorText =
                                      'Work scope is required to send quote.');
                                  return;
                                }
                                final res = await ProSupabaseService.instance
                                    .submitStructuredQuotation(
                                  jobId: job.id,
                                  laborPkr: labor,
                                  partsPkr: parts,
                                  additionalPkr: additional,
                                  workScope: scopeCtrl.text.trim(),
                                  warrantyTerms: warrantyCtrl.text.trim(),
                                  etaMinutes: etaMins,
                                );
                                if (ctx.mounted) Navigator.of(ctx).pop();
                                await _loadDashboardData();
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      res.ok
                                          ? 'Structured quotation PKR $totalPkr sent!'
                                          : (res.error ??
                                              'Could not submit quotation.'),
                                    ),
                                  ),
                                );
                              },
                              child: Text(
                                'Send quote · PKR $totalPkr',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: ProTheme.tabular,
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
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_worker == null) {
      return Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: ProTheme.cardDecoration(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 44,
                      color: ProTheme.crimson,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load your profile',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _loadError ?? 'Please check your connection and try again.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: ProTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: ProTheme.brandTeal,
                        ),
                        onPressed: _loadDashboardData,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () async {
                        await ProSupabaseService.instance.signOut();
                        widget.onSignedOut();
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final worker = _worker!;
    final issues = _buildIssues(worker);
    void openKyc() {
      Navigator.of(context)
          .push(
            MaterialPageRoute(
              builder: (_) => ProKycScreen(
                worker: worker,
                isUrdu: widget.isUrdu,
                onSubmitted: _loadDashboardData,
              ),
            ),
          )
          .then((_) => _loadDashboardData());
    }

    final body = switch (_tabIndex) {
      0 => SafeArea(
          child: ProJobsTab(
            worker: worker,
            activeJob: _activeJob,
            issues: issues,
            todayEarningsPkr: _todayEarningsPkr,
            todayJobsCount: _todayJobsCount,
            isUrdu: widget.isUrdu,
            onToggleDuty: _toggleDuty,
            onCenterGps: _centerGps,
            onOpenKyc: openKyc,
            onSimulateRing: () => _triggerIncomingRingBanner({
              'title': 'URGENT · UPS Main Breaker Tripping',
              'offerPkr': '1500',
            }),
            onOpenBid: _openQuickBidSheet,
            onRefresh: _loadDashboardData,
          ),
        ),
      1 => SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ProRadarTab(
                worker: worker,
                isUrdu: widget.isUrdu,
                onOpenBid: _openQuickBidSheet,
              ),
            ),
          ),
        ),
      2 => SafeArea(
          child: ProActiveJobScreen(
            job: _activeJob,
            isUrdu: widget.isUrdu,
            onJobChanged: _loadDashboardData,
          ),
        ),
      3 => SafeArea(
          child: ProMoneyTab(
            worker: worker,
            isUrdu: widget.isUrdu,
            onOpenSupport: () => setState(() => _tabIndex = 4),
            onRefresh: _loadDashboardData,
          ),
        ),
      _ => SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ProProfileTab(
                worker: worker,
                issues: issues,
                isUrdu: widget.isUrdu,
                isDark: widget.isDark,
                onToggleLanguage: widget.onToggleLanguage,
                onToggleDark: widget.onToggleDark,
                onRefresh: _loadDashboardData,
                onSignedOut: widget.onSignedOut,
              ),
            ),
          ),
        ),
    };

    return Scaffold(
      body: Stack(
        children: [
          body,

          // Multi-Technician Incoming Job Alert Overlay (no 10s timeout)
          if (_ringAlert != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 12,
              right: 12,
              child: Material(
                elevation: 12,
                borderRadius: BorderRadius.circular(22),
                color: ProTheme.obsidian,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.notifications_active_rounded,
                            color: ProTheme.amber,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              (_ringAlert!['title'] ?? 'New Repair Request!')
                                  .toString(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ProTheme.emerald,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const Text(
                              'OPEN',
                              style: TextStyle(
                                color: ProTheme.obsidian,
                                fontWeight: FontWeight.w900,
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          TextButton(
                            onPressed: () {
                              setState(() => _ringAlert = null);
                            },
                            child: const Text(
                              'Dismiss',
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                          const Spacer(),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: ProTheme.emerald,
                              foregroundColor: ProTheme.obsidian,
                            ),
                            onPressed: () {
                              setState(() {
                                _ringAlert = null;
                                _tabIndex = 0;
                              });
                            },
                            child: const Text(
                              'View & Respond',
                              style: TextStyle(fontWeight: FontWeight.w900),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Signature Yango-Pro-Inspired Persistent Bottom-Left Active ON/OFF Toggle
          Positioned(
            bottom: 14,
            left: 14,
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onTap: _toggleDuty,
                  child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: _activeJob != null
                        ? ProTheme.amber
                        : worker.isOnline
                            ? ProTheme.emeraldDark
                            : ProTheme.offlineSlate,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.4),
                      width: 2,
                    ),
                    boxShadow: const [
                      BoxShadow(color: Colors.black38, blurRadius: 16),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: worker.isOnline
                              ? Colors.white
                              : Colors.redAccent,
                        ),
                      )
                          .animate(
                            target: worker.isOnline ? 1 : 0,
                            onPlay: (c) => c.repeat(reverse: true),
                          )
                          .scaleXY(begin: 0.9, end: 1.25, duration: 850.ms),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'DUTY',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: Colors.white70,
                            ),
                          ),
                          Text(
                            _activeJob != null
                                ? 'BUSY'
                                : worker.isOnline
                                    ? 'Active ON'
                                    : 'Offline',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 38,
                        height: 22,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Align(
                          alignment: worker.isOnline
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: widget.isUrdu ? 'ہوم' : 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.work_outline_rounded),
            selectedIcon: const Icon(Icons.work_rounded),
            label: widget.isUrdu ? 'کام' : 'Jobs',
          ),
          NavigationDestination(
            icon: const Icon(Icons.bolt_outlined),
            selectedIcon: const Icon(Icons.bolt_rounded),
            label: widget.isUrdu ? 'جاری' : 'Active',
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
            label: widget.isUrdu ? 'آمدنی' : 'Earnings',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: issues.isNotEmpty,
              label: Text('${issues.length}'),
              child: const Icon(Icons.person_outline_rounded),
            ),
            selectedIcon: const Icon(Icons.person_rounded),
            label: widget.isUrdu ? 'پروفائل' : 'Profile',
          ),
        ],
      ),
    );
  }
}
