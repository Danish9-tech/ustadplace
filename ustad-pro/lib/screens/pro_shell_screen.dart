import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/background_gps_service.dart';
import '../services/pro_push_dispatch_service.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import '../widgets/easy_pro_ui.dart';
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
  StreamSubscription<Map<String, dynamic>>? _notifSub;
  StreamSubscription<Map<String, dynamic>>? _pushSub;
  Timer? _heartbeatTimer;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
    _notifSub = ProSupabaseService.instance
        .watchIncomingNotifications()
        .listen(_handleRealtimeNotification);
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
    _notifSub?.cancel();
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

  Future<void> _handleRealtimeNotification(Map<String, dynamic> row) async {
    final isDirect = row['is_direct'] == true ||
        row['notification_type']?.toString() == 'direct_ring';
    final isOnline = _worker?.isOnline == true;
    if (!isOnline && !isDirect) return;

    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool('pro_notifications_enabled') ?? true;
    if (!enabled) return;

    final title = (row['title'] ?? 'New Repair Request!').toString();
    final body = (row['body'] ?? 'Tap to review the job request and send your quote.').toString();
    final id = (row['id'] ?? DateTime.now().millisecondsSinceEpoch).toString();

    await ProPushDispatchService.showLocalJobRing(
      id: id,
      title: title,
      body: body,
      isDirect: isDirect,
    );
    if (!mounted) return;
    _triggerIncomingRingBanner({
      'id': id,
      'job_id': row['job_id'],
      'title': title,
      'body': body,
      'is_direct': isDirect,
    });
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

    if (nextOnline && current.kycStatus != 'verified') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          margin: EdgeInsets.fromLTRB(16, 0, 16, 78),
          content: Text('Please complete Photo Check KYC verification before going online.'),
        ),
      );
      setState(() => _tabIndex = 4);
      return;
    }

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

  void _openRadarMapSheet(ProWorkerProfile worker) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.isUrdu ? 'قریبی کام کا نقشہ' : 'Nearby Jobs Map',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ProRadarTab(
                worker: worker,
                isUrdu: widget.isUrdu,
                onOpenBid: (job) {
                  Navigator.of(ctx).pop();
                  _openQuickBidSheet(job);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openQuickBidSheet(ProJobItem job) {
    final baseAmount = job.offerPricePkr ?? _worker?.startingRatePkr ?? 800;
    showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => EasyOneTapQuoteSheet(
        job: job,
        initialAmount: baseAmount,
        isUrdu: widget.isUrdu,
        onSubmit: ({
          required int laborPkr,
          required int etaMinutes,
          required String workScope,
        }) async {
          final res =
              await ProSupabaseService.instance.submitStructuredQuotation(
            jobId: job.id,
            laborPkr: laborPkr,
            partsPkr: 0,
            additionalPkr: 0,
            workScope: workScope,
            etaMinutes: etaMinutes,
          );
          if (!res.ok) {
            return res.error ?? 'Could not submit quote.';
          }
          await _loadDashboardData();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  widget.isUrdu
                      ? 'آپ کا ریٹ PKR $laborPkr بھیج دیا گیا!'
                      : 'Quote PKR $laborPkr sent!',
                ),
              ),
            );
          }
          return null;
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
                decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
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
                        color: ProTheme.inkMuted,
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
            onOpenMap: () => _openRadarMapSheet(worker),
            onSimulateRing: () => _triggerIncomingRingBanner({
              'title': 'URGENT · UPS Main Breaker Tripping',
              'offerPkr': '1500',
            }),
            onOpenBid: _openQuickBidSheet,
            onRefresh: _loadDashboardData,
          ),
        ),
      1 => SafeArea(
          child: ProActiveJobScreen(
            job: _activeJob,
            isUrdu: widget.isUrdu,
            onJobChanged: _loadDashboardData,
          ),
        ),
      _ => SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF0F766E),
                        foregroundColor: Colors.white,
                        minimumSize: const Size(double.infinity, 54),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            appBar: AppBar(
                              title: Text(widget.isUrdu
                                  ? 'آمدنی اور پاس'
                                  : 'Earnings & Wallet'),
                            ),
                            body: ProMoneyTab(
                              worker: worker,
                              isUrdu: widget.isUrdu,
                              onOpenSupport: () => Navigator.of(context).pop(),
                              onRefresh: _loadDashboardData,
                            ),
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.account_balance_wallet_rounded),
                      label: Text(
                        widget.isUrdu
                            ? 'آمدنی اور پاس · PKR $_todayEarningsPkr'
                            : 'Earnings & Wallet · Today PKR $_todayEarningsPkr',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ),
                  ProProfileTab(
                    worker: worker,
                    issues: issues,
                    isUrdu: widget.isUrdu,
                    isDark: widget.isDark,
                    onToggleLanguage: widget.onToggleLanguage,
                    onToggleDark: widget.onToggleDark,
                    onRefresh: _loadDashboardData,
                    onSignedOut: widget.onSignedOut,
                  ),
                ],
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
                              color: _ringAlert!['is_direct'] == true
                                  ? ProTheme.amber
                                  : ProTheme.emerald,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _ringAlert!['is_direct'] == true ? 'DIRECT' : 'OPEN',
                              style: const TextStyle(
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
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex.clamp(0, 2),
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.work_outline_rounded),
            selectedIcon: const Icon(Icons.work_rounded),
            label: widget.isUrdu ? 'کام' : 'Jobs',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: _activeJob != null,
              child: const Icon(Icons.bolt_outlined),
            ),
            selectedIcon: const Icon(Icons.bolt_rounded),
            label: widget.isUrdu ? 'جاری' : 'Active',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: issues.isNotEmpty,
              label: Text('${issues.length}'),
              child: const Icon(Icons.person_outline_rounded),
            ),
            selectedIcon: const Icon(Icons.person_rounded),
            label: widget.isUrdu ? 'اکاؤنٹ' : 'Me',
          ),
        ],
      ),
    );
  }
}
