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
import 'pro_inbox_tab.dart';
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
  int _tabIndex = 0; // 0: Jobs, 1: Radar, 2: Money, 3: Inbox, 4: Profile
  bool _loading = true;
  bool _togglingDuty = false;
  ProWorkerProfile? _worker;
  ProJobItem? _activeJob;
  int _todayEarningsPkr = 0;
  int _todayJobsCount = 0;

  Map<String, dynamic>? _ringAlert;
  int _ringSecondsLeft = ProConfig.dispatchTurnSeconds;
  Timer? _ringTimer;
  StreamSubscription<Map<String, dynamic>>? _pushSub;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _pushSub = ProPushDispatchService.instance.incomingRingController.stream
        .listen(_triggerIncomingRingBanner);
  }

  @override
  void dispose() {
    _ringTimer?.cancel();
    _pushSub?.cancel();
    super.dispose();
  }

  Future<void> _loadDashboardData() async {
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
    });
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
    if (w.passDaysLeft <= 0) {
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
    _ringTimer?.cancel();
    SystemSound.play(SystemSoundType.alert);
    HapticFeedback.heavyImpact();
    setState(() {
      _ringAlert = data;
      _ringSecondsLeft = ProConfig.dispatchTurnSeconds;
    });
    _ringTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_ringSecondsLeft <= 1) {
        timer.cancel();
        setState(() => _ringAlert = null);
      } else {
        setState(() => _ringSecondsLeft -= 1);
      }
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
                    ? 'Active ON — Receiving nearby requests & 10s alerts.'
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

  void _openQuickBidSheet(ProJobItem job) {
    final baseAmount = job.offerPricePkr ?? _worker?.startingRatePkr ?? 800;
    int bidPkr = baseAmount;
    int etaMins = 15;
    final noteCtrl = TextEditingController();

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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.isUrdu ? job.titleUr : job.titleEn,
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
              Text(
                '${job.customerName} · ${zoneLabel(job.neighborhoodId, widget.isUrdu)}',
                style: const TextStyle(fontSize: 12, color: ProTheme.inkMuted),
              ),
              const SizedBox(height: 14),
              const Text(
                'Your Quote (0% Platform Fee)',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [-200, 0, 200, 500].map((delta) {
                  final amt = (baseAmount + delta).clamp(400, 50000);
                  return ChoiceChip(
                    label: Text('Rs. $amt'),
                    selected: bidPkr == amt,
                    onSelected: (_) => setSheetState(() => bidPkr = amt),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Text(
                'Arrival ETA',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [15, 30, 45].map((mins) {
                  return ChoiceChip(
                    label: Text('$mins min'),
                    selected: etaMins == mins,
                    onSelected: (_) => setSheetState(() => etaMins = mins),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Short note (e.g. Bringing tools + breaker)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ProTheme.emeraldDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () async {
                    final res = await ProSupabaseService.instance.submitBid(
                      jobId: job.id,
                      amountPkr: bidPkr,
                      etaMinutes: etaMins,
                      note: noteCtrl.text,
                    );
                    if (ctx.mounted) Navigator.of(ctx).pop();
                    await _loadDashboardData();
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          res.ok
                              ? (ProSupabaseService.instance.isDemoMode
                                  ? 'Demo Customer accepted Rs. $bidPkr! Enter PIN 4829 on Active Job.'
                                  : 'Bid Rs. $bidPkr sent (0% commission)!')
                              : (res.error ?? 'Could not submit bid.'),
                        ),
                      ),
                    );
                  },
                  child: Text(
                    'Send Bid — Rs. $bidPkr (0% Cut)',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _worker == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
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
      0 => ProJobsTab(
          worker: worker,
          activeJob: _activeJob,
          issues: issues,
          todayEarningsPkr: _todayEarningsPkr,
          todayJobsCount: _todayJobsCount,
          isUrdu: widget.isUrdu,
          onCenterGps: _centerGps,
          onOpenKyc: openKyc,
          onSimulateRing: () => _triggerIncomingRingBanner({
            'title': 'URGENT · UPS Main Breaker Tripping',
            'offerPkr': '1500',
          }),
          onOpenBid: _openQuickBidSheet,
          onRefresh: _loadDashboardData,
        ),
      1 => SafeArea(
          child: ProRadarTab(
            worker: worker,
            isUrdu: widget.isUrdu,
            onOpenBid: _openQuickBidSheet,
          ),
        ),
      2 => SafeArea(
          child: ProMoneyTab(
            worker: worker,
            isUrdu: widget.isUrdu,
            onOpenSupport: () => setState(() => _tabIndex = 3),
            onRefresh: _loadDashboardData,
          ),
        ),
      3 => SafeArea(
          child: ProInboxTab(
            worker: worker,
            issues: issues,
            isUrdu: widget.isUrdu,
            onToggleLanguage: widget.onToggleLanguage,
            onOpenKyc: openKyc,
            onOpenWallet: () {
              Navigator.of(context)
                  .push(
                    MaterialPageRoute(
                      builder: (_) =>
                          ProWalletScreen(daysLeft: worker.passDaysLeft),
                    ),
                  )
                  .then((_) => _loadDashboardData());
            },
          ),
        ),
      _ => SafeArea(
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
    };

    return Scaffold(
      body: Stack(
        children: [
          body,

          // 10-Second Incoming Ring Dispatch Overlay (Lock-Screen / Foreground Alert)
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
                              color: ProTheme.amber,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${_ringSecondsLeft}s',
                              style: const TextStyle(
                                color: ProTheme.obsidian,
                                fontWeight: FontWeight.w900,
                                fontSize: 12,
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
                              _ringTimer?.cancel();
                              setState(() => _ringAlert = null);
                            },
                            child: const Text(
                              'Silence',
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
                              _ringTimer?.cancel();
                              setState(() {
                                _ringAlert = null;
                                _tabIndex = 0;
                              });
                            },
                            child: const Text(
                              'View & Bid Now',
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
                            : ProTheme.obsidian,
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
            icon: const Icon(Icons.near_me_outlined),
            selectedIcon: const Icon(Icons.near_me_rounded),
            label: widget.isUrdu ? 'کام' : 'Jobs',
          ),
          NavigationDestination(
            icon: const Icon(Icons.radar_outlined),
            selectedIcon: const Icon(Icons.radar_rounded),
            label: widget.isUrdu ? 'ریڈار' : 'Radar',
          ),
          NavigationDestination(
            icon: const Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: const Icon(Icons.account_balance_wallet_rounded),
            label: widget.isUrdu ? 'آمدنی' : 'Money',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: issues.isNotEmpty,
              label: Text('${issues.length}'),
              child: const Icon(Icons.chat_bubble_outline_rounded),
            ),
            selectedIcon: const Icon(Icons.chat_bubble_rounded),
            label: widget.isUrdu ? 'پیغامات' : 'Inbox',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline_rounded),
            selectedIcon: const Icon(Icons.person_rounded),
            label: widget.isUrdu ? 'پروفائل' : 'Profile',
          ),
        ],
      ),
    );
  }
}
