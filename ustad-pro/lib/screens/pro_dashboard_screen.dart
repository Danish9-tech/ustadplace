import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/background_gps_service.dart';
import '../services/pro_push_dispatch_service.dart';
import '../services/pro_supabase_service.dart';
import 'pro_active_job_screen.dart';
import 'pro_wallet_screen.dart';

class ProDashboardScreen extends StatefulWidget {
  const ProDashboardScreen({super.key});

  @override
  State<ProDashboardScreen> createState() => _ProDashboardScreenState();
}

class _ProDashboardScreenState extends State<ProDashboardScreen> {
  static const Color _emerald = Color(0xFF10B981);
  static const Color _emeraldDark = Color(0xFF059669);
  static const Color _obsidian = Color(0xFF09090B);
  static const Color _amber = Color(0xFFF59E0B);

  ProWorkerProfile? _worker;
  int _tabIndex = 0; // 0: Live Jobs, 1: Active Job, 2: Manage Account
  bool _loading = true;
  bool _showMap = true;
  Map<String, dynamic>? _ringAlert;
  int _ringSecondsLeft = ProConfig.dispatchTurnSeconds;
  Timer? _ringTimer;
  StreamSubscription<Map<String, dynamic>>? _pushSub;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _rateCtrl = TextEditingController();
  final TextEditingController _expCtrl = TextEditingController();
  final TextEditingController _bioCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _pushSub = ProPushDispatchService.instance.incomingRingController.stream
        .listen(_triggerIncomingRingBanner);
  }

  @override
  void dispose() {
    _ringTimer?.cancel();
    _pushSub?.cancel();
    _nameCtrl.dispose();
    _rateCtrl.dispose();
    _expCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    setState(() => _loading = true);
    final profile = await ProSupabaseService.instance.fetchMyWorkerProfile();
    if (!mounted) return;
    if (profile != null) {
      _nameCtrl.text = profile.fullName;
      _rateCtrl.text = profile.startingRatePkr.toString();
      _expCtrl.text = profile.experienceYears.toString();
      _bioCtrl.text = profile.bioEn;
    }
    setState(() {
      _worker = profile;
      _loading = false;
    });
  }

  void _triggerIncomingRingBanner(Map<String, dynamic> data) {
    _ringTimer?.cancel();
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
    if (current == null) return;
    final nextOnline = !current.isOnline;

    double? lat;
    double? lng;
    if (nextOnline) {
      try {
        final pos = await Geolocator.getCurrentPosition();
        lat = pos.latitude;
        lng = pos.longitude;
      } catch (_) {}
    }

    await ProSupabaseService.instance.toggleDuty(
      isOnline: nextOnline,
      lat: lat,
      lng: lng,
    );
    await BackgroundGpsController.instance.setDutyTracking(nextOnline);
    await _loadProfile();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          nextOnline
              ? 'Active ON — Background GPS & 10s Ring Dispatch enabled.'
              : 'Offline — Paused incoming repair alerts.',
        ),
      ),
    );
  }

  void _openQuickBidSheet(ProJobItem job) {
    final baseAmount = job.offerPricePkr ?? _worker?.startingRatePkr ?? 800;
    int bidPkr = baseAmount;
    int etaMins = 15;
    final noteCtrl = TextEditingController();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                job.titleEn,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [0, 200, 500].map((delta) {
                  final amt = baseAmount + delta;
                  return ChoiceChip(
                    label: Text('Rs. $amt'),
                    selected: bidPkr == amt,
                    onSelected: (_) => setSheetState(() => bidPkr = amt),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [15, 30, 45].map((mins) {
                  return ChoiceChip(
                    label: Text('$mins min ETA'),
                    selected: etaMins == mins,
                    onSelected: (_) => setSheetState(() => etaMins = mins),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Short note (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _emeraldDark),
                  onPressed: () async {
                    await ProSupabaseService.instance.submitBid(
                      jobId: job.id,
                      amountPkr: bidPkr,
                      etaMinutes: etaMins,
                      note: noteCtrl.text,
                    );
                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Bid Rs. $bidPkr sent (0% commission)!'),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final worker = _worker ??
        ProWorkerProfile(
          id: 'preview',
          fullName: 'Verified Ustad',
          fullNameUr: 'تصدیق شدہ استاد',
          phone: '+92 300-0000000',
          trade: 'electrician',
          experienceYears: 5,
          kycStatus: 'verified',
          isOnline: true,
          isBusy: false,
          isSuspended: false,
          rating: 5.0,
          reviewCount: 1,
          completedJobs: 1,
          startingRatePkr: 700,
          neighborhoodId: 'johar-7',
          lat: 24.9180,
          lng: 67.1245,
          passExpiresAt: DateTime.now().add(const Duration(days: 21)),
          bioEn: 'Sign in with your verified Ustad account for live dispatch.',
        );

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'UstadPlace Pro',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProWalletScreen(daysLeft: worker.passDaysLeft),
              ),
            ),
            icon: const Icon(Icons.credit_card_rounded, color: _amber),
            label: Text('${worker.passDaysLeft}d Pass'),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Top Segmented Tabs
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: SegmentedButton<int>(
                  segments: const [
                    ButtonSegment(value: 0, label: Text('Live Jobs')),
                    ButtonSegment(value: 1, label: Text('Active Job')),
                    ButtonSegment(value: 2, label: Text('Account')),
                  ],
                  selected: {_tabIndex},
                  onSelectionChanged: (s) => setState(() => _tabIndex = s.first),
                ),
              ),

              if (_ringAlert != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _amber.withValues(alpha: 0.2),
                    border: Border.all(color: _amber, width: 2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active_rounded, color: _amber),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Incoming Request · ${_ringSecondsLeft}s left before escalation',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _ringAlert = null),
                        child: const Text('Silence'),
                      ),
                    ],
                  ),
                ),

              Expanded(
                child: _tabIndex == 0
                    ? _buildLiveJobsTab(worker)
                    : _tabIndex == 1
                        ? const ProActiveJobScreen()
                        : _buildAccountTab(worker),
              ),
            ],
          ),

          // Yango Pro Floating Bottom-Left Active ON / OFF Button
          Positioned(
            bottom: 20,
            left: 16,
            child: SafeArea(
              top: false,
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: GestureDetector(
                  onTap: _toggleDuty,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                    decoration: BoxDecoration(
                      color: worker.isBusy
                          ? _amber
                          : worker.isOnline
                              ? _emeraldDark
                              : _obsidian,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 2,
                      ),
                      boxShadow: const [
                        BoxShadow(color: Colors.black45, blurRadius: 18),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 11,
                          height: 11,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: worker.isOnline ? Colors.white : Colors.redAccent,
                          ),
                        )
                            .animate(
                              target: worker.isOnline ? 1 : 0,
                              onPlay: (c) => c.repeat(reverse: true),
                            )
                            .scaleXY(begin: 0.9, end: 1.25, duration: 850.ms),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'DUTY STATUS',
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                color: Colors.white70,
                              ),
                            ),
                            Text(
                              worker.isBusy
                                  ? 'BUSY ON JOB'
                                  : worker.isOnline
                                      ? 'Active ON'
                                      : 'Offline',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 44,
                          height: 24,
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
                              width: 20,
                              height: 20,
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
    );
  }

  Widget _buildLiveJobsTab(ProWorkerProfile worker) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: [
        if (_showMap)
          Container(
            height: 200,
            margin: const EdgeInsets.only(bottom: 14),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(24)),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: LatLng(worker.lat, worker.lng),
                initialZoom: 14,
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: const ['a', 'b', 'c'],
                  userAgentPackageName: ProConfig.bundleId,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: LatLng(worker.lat, worker.lng),
                      width: 42,
                      height: 42,
                      child: const Icon(
                        Icons.navigation_rounded,
                        color: _emeraldDark,
                        size: 32,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Open Requests (${worker.trade})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            TextButton(
              onPressed: () => setState(() => _showMap = !_showMap),
              child: Text(_showMap ? 'Hide Map' : 'Show Map'),
            ),
          ],
        ),
        StreamBuilder<List<ProJobItem>>(
          stream: ProSupabaseService.instance.watchOpenJobsForTrade(worker.trade),
          builder: (ctx, snap) {
            final jobs = snap.data ?? [];
            if (jobs.isEmpty) {
              return const Card(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No open requests right now. Keep your bottom-left Active switch ON.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            return Column(
              children: jobs.map((job) {
                final km = haversineKm(worker.lat, worker.lng, job.lat, job.lng);
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '$km km away',
                              style: const TextStyle(
                                color: _emeraldDark,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              job.offerPricePkr != null
                                  ? 'Rs. ${job.offerPricePkr}'
                                  : 'Open Offer',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: _amber,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          job.titleEn,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(job.description),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: _obsidian,
                            ),
                            onPressed: () => _openQuickBidSheet(job),
                            icon: const Icon(Icons.gavel_rounded, size: 18),
                            label: const Text('Place 1-Tap Bid (0% Cut)'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildAccountTab(ProWorkerProfile worker) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        const Text(
          'Manage Account & Starting Rate',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _nameCtrl,
          decoration: const InputDecoration(
            labelText: 'Display Name',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _rateCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Starting Visit Rate (PKR)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _expCtrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Experience (Years)',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _bioCtrl,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Skills & Tools Bio',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            backgroundColor: _emeraldDark,
          ),
          onPressed: () async {
            await ProSupabaseService.instance.updateAccountSettings(
              fullName: _nameCtrl.text,
              startingRatePkr: int.tryParse(_rateCtrl.text) ?? 700,
              experienceYears: int.tryParse(_expCtrl.text) ?? 1,
              bioEn: _bioCtrl.text,
            );
            await _loadProfile();
            if (!mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Profile settings saved!')),
            );
          },
          icon: const Icon(Icons.save_rounded),
          label: const Text('Save Account Changes'),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => ProSupabaseService.instance.signOut(),
          icon: const Icon(Icons.logout_rounded),
          label: const Text('Sign Out'),
        ),
      ],
    );
  }
}
