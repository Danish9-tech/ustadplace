import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import 'pro_active_job_screen.dart';
import 'pro_chat_screen.dart';

class ProJobsTab extends StatefulWidget {
  final ProWorkerProfile worker;
  final ProJobItem? activeJob;
  final List<ProDiagnosticIssue> issues;
  final int todayEarningsPkr;
  final int todayJobsCount;
  final bool isUrdu;
  final VoidCallback onCenterGps;
  final VoidCallback onOpenKyc;
  final VoidCallback onSimulateRing;
  final void Function(ProJobItem job) onOpenBid;
  final VoidCallback onRefresh;

  const ProJobsTab({
    super.key,
    required this.worker,
    required this.activeJob,
    required this.issues,
    required this.todayEarningsPkr,
    required this.todayJobsCount,
    required this.isUrdu,
    required this.onCenterGps,
    required this.onOpenKyc,
    required this.onSimulateRing,
    required this.onOpenBid,
    required this.onRefresh,
  });

  @override
  State<ProJobsTab> createState() => _ProJobsTabState();
}

class _ProJobsTabState extends State<ProJobsTab> {
  final MapController _mapCtrl = MapController();
  final AudioPlayer _voicePlayer = AudioPlayer();
  String? _playingJobId;

  @override
  void dispose() {
    _voicePlayer.dispose();
    super.dispose();
  }

  Future<void> _playCustomerVoice(ProJobItem job) async {
    if (_playingJobId == job.id) {
      await _voicePlayer.stop();
      if (mounted) setState(() => _playingJobId = null);
      return;
    }
    final signed = await ProSupabaseService.instance
        .resolveJobMediaUrl(job.voiceNoteUrl);
    if (signed == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Customer voice note preview unavailable.')),
        );
      }
      return;
    }
    if (mounted) setState(() => _playingJobId = job.id);
    await _voicePlayer.stop();
    await _voicePlayer.play(UrlSource(signed));
  }

  Future<void> _openJobChat(ProJobItem job) async {
    final thread = await ProSupabaseService.instance.getOrCreateChatThread(
      jobId: job.id,
      customerId: job.customerId ?? 'demo-customer',
    );
    if (!mounted || thread == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProChatScreen(
          thread: thread,
          peerName: job.customerName,
          jobTitle: widget.isUrdu ? job.titleUr : job.titleEn,
          onOpenQuote: () => widget.onOpenBid(job),
        ),
      ),
    );
  }

  void _openSafetySheet() {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'UstadPlace Pro Safety Shield',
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
                const SizedBox(height: 6),
                const Text(
                  'Share your live job location or contact emergency support immediately.',
                  style: TextStyle(color: ProTheme.inkMuted),
                ),
                const SizedBox(height: 14),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: ProTheme.crimson,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () {
                    launchUrl(Uri.parse('tel:15'));
                  },
                  icon: const Icon(Icons.emergency_rounded),
                  label: const Text('Call Police Helpline (15)'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: () {
                    launchUrl(
                      Uri.parse(
                        'https://wa.me/${ProConfig.supportWhatsAppNumber}?text=Safety%20SOS%20from%20Ustad%20${Uri.encodeComponent(widget.worker.fullName)}',
                      ),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  icon: const Icon(Icons.shield_rounded, color: ProTheme.emeraldDark),
                  label: const Text('Message UstadPlace Safety Desk'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.worker;
    final activeJob = widget.activeJob;
    final isUrdu = widget.isUrdu;

    final Color bannerColor;
    final String bannerText;
    if (activeJob != null) {
      bannerColor = ProTheme.amber;
      bannerText = isUrdu
          ? 'جاری کام: ${activeJob.titleUr}'
          : 'Active Job · Navigate & Verify PIN';
    } else if (!w.isOnline) {
      bannerColor = ProTheme.crimson;
      bannerText = isUrdu
          ? 'آف لائن — آرڈرز کے لیے Active ON کریں'
          : 'Orders paused — tap bottom-left Active ON';
    } else if (w.kycStatus != 'verified') {
      bannerColor = ProTheme.amber;
      bannerText = 'Photo Check Pending — Tap to verify CNIC';
    } else {
      bannerColor = ProTheme.emeraldDark;
      bannerText =
          'Online · ${ProConfig.tradeMeta(w.trade).labelEn} in ${zoneLabel(w.neighborhoodId, isUrdu)}';
    }

    return StreamBuilder<List<ProJobItem>>(
      stream: ProSupabaseService.instance.watchOpenJobs(tradeFilter: w.trade),
      builder: (context, snap) {
        final openJobs = snap.data ?? [];

        return Stack(
          children: [
            // 1. Full-Bleed Map Area (like Yango Pro Trips map)
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapCtrl,
                options: MapOptions(
                  initialCenter: LatLng(w.lat, w.lng),
                  initialZoom: 13.8,
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: ProConfig.bundleId,
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(w.lat, w.lng),
                        width: 48,
                        height: 48,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: (w.isOnline
                                    ? ProTheme.emerald
                                    : ProTheme.crimson)
                                .withValues(alpha: 0.22),
                            border: Border.all(
                              color: w.isOnline
                                  ? ProTheme.emeraldDark
                                  : ProTheme.crimson,
                              width: 3,
                            ),
                          ),
                          child: Center(
                            child: Icon(
                              Icons.navigation_rounded,
                              size: 20,
                              color: w.isOnline
                                  ? ProTheme.emeraldDark
                                  : ProTheme.crimson,
                            ),
                          ),
                        ),
                      ),
                      ...openJobs.map(
                        (job) => Marker(
                          point: LatLng(job.lat, job.lng),
                          width: 92,
                          height: 38,
                          child: GestureDetector(
                            onTap: () => widget.onOpenBid(job),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: ProTheme.obsidian,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: ProTheme.emerald,
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 8,
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  job.offerPricePkr != null
                                      ? 'Rs.${job.offerPricePkr}'
                                      : 'Bid Now',
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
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

            // 2. Top Edge-to-Edge Status Banner (Yango Pro style)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: GestureDetector(
                onTap: w.kycStatus != 'verified' ? widget.onOpenKyc : null,
                child: Container(
                  color: bannerColor,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    MediaQuery.of(context).padding.top + 8,
                    16,
                    10,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          bannerText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // 3. Floating Map Controls (GPS Left + Safety Shield Right)
            Positioned(
              left: 14,
              top: MediaQuery.of(context).padding.top + 56,
              child: FloatingActionButton.small(
                heroTag: 'pro_gps_btn',
                backgroundColor: Colors.white,
                foregroundColor: ProTheme.inkPrimary,
                onPressed: () {
                  widget.onCenterGps();
                  _mapCtrl.move(LatLng(w.lat, w.lng), 14.3);
                },
                child: const Icon(Icons.my_location_rounded),
              ),
            ),
            Positioned(
              right: 14,
              top: MediaQuery.of(context).padding.top + 56,
              child: FloatingActionButton.small(
                heroTag: 'pro_safety_btn',
                backgroundColor: Colors.white,
                foregroundColor: ProTheme.inkPrimary,
                onPressed: _openSafetySheet,
                child: const Icon(Icons.shield_outlined),
              ),
            ),

            // 4. Yango-Style Draggable Bottom Sheet
            DraggableScrollableSheet(
              initialChildSize: activeJob != null ? 0.62 : 0.44,
              minChildSize: 0.34,
              maxChildSize: 0.90,
              snap: true,
              snapSizes: const [0.44, 0.72, 0.90],
              builder: (ctx, scrollCtrl) {
                return Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 20),
                    ],
                  ),
                  child: ListView(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Priority & Today's Cash KPI Row (matches Yango Pro sheet header)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.auto_awesome_rounded,
                                    color: ProTheme.emeraldDark,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${w.priorityScore}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const Text(
                                        'Priority',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: ProTheme.inkMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 1,
                              height: 30,
                              color: Colors.grey.withValues(alpha: 0.25),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 14),
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.account_balance_wallet_rounded,
                                      color: ProTheme.inkPrimary,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Rs. ${widget.todayEarningsPkr}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            fontSize: 16,
                                          ),
                                        ),
                                        Text(
                                          '${widget.todayJobsCount} jobs today',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: ProTheme.inkMuted,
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
                      const SizedBox(height: 12),

                      if (widget.issues.isNotEmpty && activeJob == null)
                        Card(
                          color: ProTheme.amber.withValues(alpha: 0.14),
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            onTap: widget.onOpenKyc,
                            leading: const Icon(
                              Icons.info_outline_rounded,
                              color: ProTheme.amber,
                            ),
                            title: Text(
                              isUrdu
                                  ? widget.issues.first.titleUr
                                  : widget.issues.first.titleEn,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              isUrdu
                                  ? widget.issues.first.detailUr
                                  : widget.issues.first.detailEn,
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                          ),
                        ),

                      if (activeJob != null) ...[
                        SizedBox(
                          height: 440,
                          child: ProActiveJobScreen(
                            job: activeJob,
                            isUrdu: isUrdu,
                            onJobChanged: widget.onRefresh,
                          ),
                        ),
                      ] else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isUrdu
                                  ? 'قریبی کام (${openJobs.length})'
                                  : 'Nearby Requests (${openJobs.length})',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            TextButton.icon(
                              onPressed: widget.onSimulateRing,
                              icon: const Icon(
                                Icons.notifications_active_rounded,
                                size: 16,
                              ),
                              label: const Text('Test Alert'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (openJobs.isEmpty)
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Column(
                                children: [
                                  Text(
                                    'No open requests in your trade right now.',
                                    style: TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                  SizedBox(height: 6),
                                  Text(
                                    'Keep your bottom-left Active ON switch enabled to receive nearby job alerts.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: ProTheme.inkMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          ...openJobs.map((job) {
                            final km =
                                haversineKm(w.lat, w.lng, job.lat, job.lng);
                            return Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: ProTheme.emerald
                                                    .withValues(alpha: 0.14),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '$km km · ${job.urgency == 'emergency' ? 'URGENT' : 'Today'}',
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: ProTheme.emeraldDark,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                          Text(
                                            job.offerPricePkr != null
                                                ? 'PKR ${job.offerPricePkr}'
                                                : 'Open Quote',
                                            style: const TextStyle(
                                              fontSize: 17,
                                              fontWeight: FontWeight.w900,
                                              color: ProTheme.amber,
                                              fontFeatures: ProTheme.tabular,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      isUrdu ? job.titleUr : job.titleEn,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      job.description,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: ProTheme.inkMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    if (job.voiceNoteUrl != null &&
                                        job.voiceNoteUrl!.isNotEmpty) ...[
                                      OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          foregroundColor:
                                              ProTheme.emeraldDark,
                                        ),
                                        onPressed: () =>
                                            _playCustomerVoice(job),
                                        icon: Icon(
                                          _playingJobId == job.id
                                              ? Icons.stop_circle_outlined
                                              : Icons.play_circle_outline_rounded,
                                          size: 18,
                                        ),
                                        label: Text(
                                          _playingJobId == job.id
                                              ? 'Stop Customer Voice Note'
                                              : 'Play Customer Voice Note',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                    ],
                                    if (job.photoUrls.isNotEmpty) ...[
                                      SizedBox(
                                        height: 64,
                                        child: ListView.separated(
                                          scrollDirection: Axis.horizontal,
                                          itemCount: job.photoUrls.length,
                                          separatorBuilder: (_, __) =>
                                              const SizedBox(width: 8),
                                          itemBuilder: (ctx, idx) {
                                            return FutureBuilder<String?>(
                                              future: ProSupabaseService
                                                  .instance
                                                  .resolveJobMediaUrl(
                                                      job.photoUrls[idx]),
                                              builder: (ctx, imgSnap) {
                                                final url = imgSnap.data;
                                                return Container(
                                                  width: 64,
                                                  height: 64,
                                                  clipBehavior: Clip.antiAlias,
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade200,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                  ),
                                                  child: url != null
                                                      ? Image.network(
                                                          url,
                                                          fit: BoxFit.cover,
                                                        )
                                                      : const Icon(
                                                          Icons.image_outlined,
                                                          size: 20,
                                                          color:
                                                              ProTheme.inkMuted,
                                                        ),
                                                );
                                              },
                                            );
                                          },
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                    ],
                                    Row(
                                      children: [
                                        OutlinedButton.icon(
                                          onPressed: () => _openJobChat(job),
                                          icon: const Icon(
                                            Icons.chat_bubble_outline_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Chat'),
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: FilledButton.icon(
                                            style: FilledButton.styleFrom(
                                              backgroundColor:
                                                  ProTheme.obsidian,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                            ),
                                            onPressed: () =>
                                                widget.onOpenBid(job),
                                            icon: const Icon(
                                              Icons.receipt_long_rounded,
                                              size: 16,
                                            ),
                                            label: const Text(
                                              'Send Quote',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                      ],
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
