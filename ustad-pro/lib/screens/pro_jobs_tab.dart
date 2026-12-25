import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../config/pro_config.dart';
import '../design/astryx_pro.dart';
import '../models/pro_models.dart';
import '../services/pro_prd_service.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import '../widgets/easy_pro_ui.dart';
import 'pro_chat_screen.dart';
import 'pro_insights_screen.dart';
import 'pro_safety_screen.dart';
import 'pro_schedule_screen.dart';

class ProJobsTab extends StatefulWidget {
  final ProWorkerProfile worker;
  final ProJobItem? activeJob;
  final List<ProDiagnosticIssue> issues;
  final int todayEarningsPkr;
  final int todayJobsCount;
  final bool isUrdu;
  final VoidCallback onToggleDuty;
  final VoidCallback onCenterGps;
  final VoidCallback onOpenKyc;
  final VoidCallback onSimulateRing;
  final void Function(ProJobItem job) onOpenBid;
  final VoidCallback onRefresh;
  final VoidCallback? onOpenMap;

  const ProJobsTab({
    super.key,
    required this.worker,
    required this.activeJob,
    required this.issues,
    required this.todayEarningsPkr,
    required this.todayJobsCount,
    required this.isUrdu,
    required this.onToggleDuty,
    required this.onCenterGps,
    required this.onOpenKyc,
    required this.onSimulateRing,
    required this.onOpenBid,
    required this.onRefresh,
    this.onOpenMap,
  });

  @override
  State<ProJobsTab> createState() => _ProJobsTabState();
}

class _ProJobsTabState extends State<ProJobsTab> {
  final AudioPlayer _voicePlayer = AudioPlayer();
  String? _playingJobId;
  Map<String, Map<String, dynamic>> _myQuotesByJob = const {};
  List<Map<String, dynamic>> _quoteHistory = const [];

  @override
  void initState() {
    super.initState();
    _loadMyQuotes();
  }

  Future<void> _loadMyQuotes() async {
    final results = await Future.wait([
      ProSupabaseService.instance.fetchMyQuotesByJob(),
      ProSupabaseService.instance.fetchQuoteHistory(),
    ]);
    if (!mounted) return;
    setState(() {
      _myQuotesByJob = results[0] as Map<String, Map<String, dynamic>>;
      _quoteHistory = results[1] as List<Map<String, dynamic>>;
    });
  }

  final Set<String> _respondedJobIds = <String>{};
  String _jobFilter = 'all'; // all | direct | voice | photo

  Future<void> _respondNoPrice(ProJobItem job, bool accept) async {
    final res = await ProPrdService.instance.respondToRequest(
      jobId: job.id,
      accept: accept,
    );
    if (!mounted) return;
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not respond right now.')),
      );
      return;
    }
    setState(() => _respondedJobIds.add(job.id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accept
              ? 'Accepted (no price required) · قبول کر لیا گیا'
              : 'Request declined · رد کر دیا گیا',
        ),
      ),
    );
    widget.onRefresh();
  }

  Future<void> _confirmCancelOrDeleteQuote({
    required String quotationId,
    required String jobId,
    required String action,
  }) async {
    final isDelete = action == 'delete';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDelete ? 'Delete quote?' : 'Cancel quote?'),
        content: Text(
          isDelete
              ? 'This quote will be removed from active views and kept read-only in Job History.'
              : 'This quote will be withdrawn and moved to Job History. It cannot be accepted or resubmitted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ProTheme.crimson),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isDelete ? 'Delete' : 'Cancel Quote'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final nextMap = Map<String, Map<String, dynamic>>.from(_myQuotesByJob);
    if (nextMap[jobId] != null) {
      nextMap[jobId] = {
        ...nextMap[jobId]!,
        'status': isDelete ? 'deleted' : 'withdrawn',
      };
    }
    setState(() => _myQuotesByJob = nextMap);

    final res = await ProSupabaseService.instance.cancelOrDeleteQuotation(
      quotationId: quotationId,
      action: action,
    );
    if (!mounted) return;
    if (!res.ok) {
      await _loadMyQuotes();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not update quote.')),
      );
      return;
    }
    await _loadMyQuotes();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isDelete
              ? 'Quote deleted and saved in Job History.'
              : 'Quote withdrawn and moved to Job History.',
        ),
      ),
    );
  }

  Widget _buildMyQuoteActions(ProJobItem job, {bool onDark = false}) {
    final q = _myQuotesByJob[job.id];
    if (q == null) return const SizedBox.shrink();
    final status = (q['status'] ?? '').toString();
    final qid = (q['id'] ?? '').toString();
    if (status == 'pending' && qid.isNotEmpty) {
      final total = q['total_pkr'] ??
          ((q['labor_pkr'] as int? ?? 0) +
              (q['parts_pkr'] as int? ?? 0) +
              (q['additional_pkr'] as int? ?? 0));
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: onDark
                ? Colors.white.withValues(alpha: 0.12)
                : ProTheme.onlineSoftBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Your quote: PKR $total (pending)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: onDark ? Colors.white : ProTheme.emeraldDark,
                  ),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor:
                      onDark ? const Color(0xFFFCA5A5) : ProTheme.crimson,
                  minimumSize: const Size(48, 36),
                ),
                onPressed: () => _confirmCancelOrDeleteQuote(
                  quotationId: qid,
                  jobId: job.id,
                  action: 'withdraw',
                ),
                child: const Text('Cancel'),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: onDark ? Colors.white70 : ProTheme.inkMuted,
                  minimumSize: const Size(48, 36),
                ),
                onPressed: () => _confirmCancelOrDeleteQuote(
                  quotationId: qid,
                  jobId: job.id,
                  action: 'delete',
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ),
      );
    }
    if (status == 'withdrawn' || status == 'cancelled' || status == 'deleted') {
      final byRole = (q['cancelled_by_role'] ?? '').toString();
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(
          byRole.isNotEmpty
              ? 'Quote ${status.toUpperCase()} by $byRole (in Job History)'
              : 'Quote ${status.toUpperCase()} (in Job History)',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: onDark ? Colors.white70 : ProTheme.inkMuted,
          ),
        ),
      );
    }
    return const SizedBox.shrink();
  }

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

  Future<void> _openCustomerProfileSheet(ProJobItem job) async {
    final customerId = job.customerId;
    if (customerId == null || customerId.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: FutureBuilder<Map<String, dynamic>?>(
            future: ProSupabaseService.instance.fetchCustomerProfileForWorker(
              customerId: customerId,
              jobId: job.id,
            ),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 160,
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final data = snap.data;
              final fullName =
                  (data?['full_name'] ?? job.customerName).toString();
              final homeAddress =
                  (data?['home_address'] ?? job.addressNote).toString();
              final areaId =
                  (data?['neighborhood_id'] ?? job.neighborhoodId).toString();
              final phoneDisplay =
                  (data?['phone_display'] ?? 'Hidden until quote accepted')
                      .toString();
              final phoneUnlocked = data?['phone_unlocked'] == true;
              final totalJobs = data?['total_jobs'] ?? 1;
              final completedJobs = data?['completed_jobs'] ?? 0;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: ProTheme.brandTeal.withValues(alpha: 0.14),
                        child: Text(
                          fullName.isNotEmpty ? fullName[0].toUpperCase() : 'C',
                          style: const TextStyle(
                            color: ProTheme.brandTeal,
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fullName,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '${zoneLabel(areaId, widget.isUrdu)} · $totalJobs requests ($completedJobs completed)',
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
                  const SizedBox(height: 16),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.home_outlined, color: ProTheme.brandTeal),
                    title: const Text('Saved Home Address',
                        style: TextStyle(fontSize: 12, color: ProTheme.inkMuted)),
                    subtitle: Text(
                      homeAddress,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                  ),
                  if (job.addressNote.trim().isNotEmpty &&
                      job.addressNote.trim() != homeAddress.trim())
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.place_outlined, color: ProTheme.brandTeal),
                      title: const Text('Job Landmark / Note',
                          style: TextStyle(fontSize: 12, color: ProTheme.inkMuted)),
                      subtitle: Text(
                        job.addressNote,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                      ),
                    ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      phoneUnlocked ? Icons.phone_rounded : Icons.lock_outline_rounded,
                      color: phoneUnlocked ? ProTheme.emeraldDark : ProTheme.inkMuted,
                    ),
                    title: const Text('Contact Number',
                        style: TextStyle(fontSize: 12, color: ProTheme.inkMuted)),
                    subtitle: Text(
                      phoneDisplay,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: phoneUnlocked ? ProTheme.emeraldDark : ProTheme.inkMuted,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.worker;
    final isUrdu = widget.isUrdu;

    return StreamBuilder<List<ProJobItem>>(
      stream: ProSupabaseService.instance.watchOpenJobs(tradeFilter: w.trade),
      builder: (context, snap) {
        final openJobs = snap.data ?? [];
        final filteredJobs = openJobs.where((j) {
          switch (_jobFilter) {
            case 'direct':
              return j.directWorkerId == w.id;
            case 'voice':
              return (j.voiceNoteUrl ?? '').isNotEmpty;
            case 'photo':
              return j.photoUrls.isNotEmpty;
            default:
              return true;
          }
        }).toList();
        final featured = filteredJobs.isNotEmpty ? filteredJobs.first : null;
        final rest = filteredJobs.length > 1
            ? filteredJobs.sublist(1)
            : <ProJobItem>[];

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: RefreshIndicator(
              onRefresh: () async => widget.onRefresh(),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                children: [
                  // Header: Greeting + Name + Prominent Online / Offline Pill
                  // Pill positioned with adequate top margin to avoid overflow below
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Assalam-o-Alaikum',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: ProTheme.inkMuted,
                              ),
                            ),
                            Text(
                              w.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: Theme.of(context).colorScheme.onSurface,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ],
                        ),
                      ),
      const SizedBox(width: 8),
                      if (widget.onOpenMap != null)
                        IconButton.filledTonal(
                          tooltip: widget.isUrdu ? 'نقشہ دیکھیں' : 'Open Map',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: widget.onOpenMap,
                          icon: const Icon(Icons.map_outlined, size: 22),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Mega unmistakable ON/OFF duty toggle (open-ui Cash App pattern)
                  EasyDutyTogglePill(
                    isOnline: w.isOnline,
                    isUrdu: widget.isUrdu,
                    onToggle: widget.onToggleDuty,
                  ),
                  const SizedBox(height: 12),

                  // Daily Goal & Streak Card (inspired by Main.dc.html, strictly brand tokens)
                  Builder(
                    builder: (context) {
                      const dailyTarget = 5000;
                      final ratio = (widget.todayEarningsPkr / dailyTarget)
                          .clamp(0.0, 1.0);
                      final pct = (ratio * 100).round();
                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: ProTheme.brandInk,
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Theme.of(context).brightness == Brightness.dark
                                  ? Border.all(color: const Color(0xFF334155))
                                  : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  widget.isUrdu ? 'آج کا ہدف' : 'Daily goal',
                                  style: const TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  '$pct%',
                                  style: const TextStyle(
                                    color: Color(0xFF5EEAD4),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: ProTheme.tabular,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  'PKR ${widget.todayEarningsPkr}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: ProTheme.tabular,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Text(
                                  'of PKR 5,000',
                                  style: TextStyle(
                                    color: Color(0xFFCBD5E1),
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 8,
                                backgroundColor: const Color(0xFF334155),
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFF5EEAD4),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),

                  // Meta Astryx Frame-First Tools Section (replaces boxy mini-tiles)
                  ProAstryxSection(
                    label: widget.isUrdu ? 'ٹولز اور حفاظت' : 'Workspace tools',
                    child: ProAstryxListGroup(
                      children: [
                        ProAstryxRow(
                          icon: Icons.insights_rounded,
                          title: widget.isUrdu ? 'کارکردگی' : 'Performance insights',
                          subtitle: widget.isUrdu
                              ? 'لیول اور ریٹنگ بڑھانے کے طریقے'
                              : 'Level progress, metrics & tips',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProInsightsScreen(
                                worker: w,
                                isUrdu: widget.isUrdu,
                              ),
                            ),
                          ),
                        ),
                        ProAstryxRow(
                          icon: Icons.schedule_rounded,
                          title: widget.isUrdu ? 'دستیابی اور وقفہ' : 'Availability & break mode',
                          subtitle: widget.isUrdu
                              ? 'کام کے دن اور اوقات سیٹ کریں'
                              : 'Working days, hours & pause mode',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProScheduleScreen(
                                isUrdu: widget.isUrdu,
                              ),
                            ),
                          ),
                        ),
                        ProAstryxRow(
                          icon: Icons.shield_outlined,
                          iconColor: ProTheme.emeraldDark,
                          title: widget.isUrdu ? 'حفاظتی مرکز' : 'Safety center',
                          subtitle: widget.isUrdu
                              ? 'SOS الرٹ، 15 اور 1122 فوری کال'
                              : 'SOS alert, live share & 15 / 1122',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProSafetyScreen(
                                isUrdu: widget.isUrdu,
                              ),
                            ),
                          ),
                        ),
                        ProAstryxRow(
                          icon: Icons.map_outlined,
                          title: widget.isUrdu ? 'علاقے کا نقشہ' : 'Zone map',
                          subtitle: widget.isUrdu
                              ? 'اپنا لائیو مقام اور قریبی علاقے دیکھیں'
                              : 'Live GPS position & nearby demand',
                          onTap: widget.onOpenMap ?? widget.onCenterGps,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // 3 Compact KPI Cards (Today | Jobs done | Rating)
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PKR ${widget.todayEarningsPkr}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontFeatures: ProTheme.tabular,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Today',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: ProTheme.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${widget.todayJobsCount}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: ProTheme.brandTeal,
                                  fontFeatures: ProTheme.tabular,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Jobs done',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: ProTheme.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '★ ${w.rating.toStringAsFixed(1)}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w900,
                                  color: ProTheme.amber,
                                  fontFeatures: ProTheme.tabular,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Rating',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: ProTheme.inkMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // Pending KYC helper banner if unverified
                  if (w.kycStatus != 'verified') ...[
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: widget.onOpenKyc,
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark ? ProTheme.amber.withValues(alpha: 0.16) : ProTheme.amberSoftBg,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: ProTheme.amber.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.verified_user_outlined,
                                color: ProTheme.amber),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Verification pending — upload CNIC & selfie to unlock going Online.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Theme.of(context).colorScheme.onSurface,
                                ),
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded),
                          ],
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'NEW NEAR YOU',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                          color: ProTheme.inkMuted,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: ProTheme.onlineSoftBg,
                          borderRadius:
                              BorderRadius.circular(ProTheme.pillRadius),
                        ),
                        child: Text(
                          '${filteredJobs.length} open',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: ProTheme.emeraldDark,
                            fontFeatures: ProTheme.tabular,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final f in const [
                          ('all', 'All'),
                          ('direct', 'Direct'),
                          ('voice', 'Voice note'),
                          ('photo', 'Photos'),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                f.$2,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              selected: _jobFilter == f.$1,
                              selectedColor: const Color(0xFF0F766E),
                              labelStyle: TextStyle(
                                color: _jobFilter == f.$1
                                    ? Colors.white
                                    : Theme.of(context).colorScheme.onSurface,
                              ),
                              onSelected: (_) =>
                                  setState(() => _jobFilter = f.$1),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  if (featured == null)
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                      child: const Column(
                        children: [
                          Icon(Icons.radar_rounded,
                              size: 36, color: ProTheme.brandTeal),
                          SizedBox(height: 8),
                          Text(
                            'No open requests in your trade right now.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Keep your Online switch active to receive new customer repair requests.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: ProTheme.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    )
                  else ...[
                    // Featured Dark #0F172A Card for Top Urgent/Nearest Job
                    Builder(
                      builder: (_) {
                        final km = haversineKm(
                            w.lat, w.lng, featured.lat, featured.lng);
                        final isDark =
                            Theme.of(context).brightness == Brightness.dark;
                        return Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: ProTheme.brandInk,
                            borderRadius: BorderRadius.circular(22),
                            border: isDark
                                ? Border.all(
                                    color: const Color(0xFF334155),
                                    width: 1,
                                  )
                                : null,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(
                                          ProTheme.pillRadius),
                                    ),
                                    child: Text(
                                      '${ProConfig.tradeMeta(featured.trade).labelEn} · ${featured.urgency == 'emergency' ? 'Urgent' : 'Today'}',
                                      style: const TextStyle(
                                        color: Color(0xFF5EEAD4),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$km km',
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: ProTheme.tabular,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (featured.directWorkerId == w.id) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: ProTheme.amber,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Text(
                                    'DIRECT REQUEST FOR YOU',
                                    style: TextStyle(
                                      color: ProTheme.obsidian,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                              ],
                              Text(
                                isUrdu ? featured.titleUr : featured.titleEn,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 6),
                              InkWell(
                                onTap: () => _openCustomerProfileSheet(featured),
                                child: Row(
                                  children: [
                                    const Icon(Icons.person_outline_rounded,
                                        size: 15, color: Color(0xFF5EEAD4)),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        '${featured.customerName} · ${featured.addressNote}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const Text(
                                      'View profile',
                                      style: TextStyle(
                                        color: Color(0xFF5EEAD4),
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${featured.photoUrls.length} photos${featured.voiceNoteUrl != null ? ' · Voice note' : ''}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  OutlinedButton.icon(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                          color: Colors.white38),
                                    ),
                                    onPressed: () => _openJobChat(featured),
                                    icon: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 16),
                                    label: const Text('Chat'),
                                  ),
                                  const SizedBox(width: 8),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.white,
                                      side: const BorderSide(
                                        color: Colors.white38,
                                      ),
                                      minimumSize: const Size(0, 48),
                                    ),
                                    onPressed: _respondedJobIds
                                            .contains(featured.id)
                                        ? null
                                        : () => _respondNoPrice(featured, false),
                                    child: Text(
                                      widget.isUrdu ? 'رد' : 'Decline',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: const Color(0xFF0F766E),
                                        foregroundColor: Colors.white,
                                        minimumSize: const Size(0, 48),
                                      ),
                                      onPressed: _respondedJobIds
                                              .contains(featured.id)
                                          ? null
                                          : () =>
                                              _respondNoPrice(featured, true),
                                      child: Text(
                                        _respondedJobIds.contains(featured.id)
                                            ? (widget.isUrdu
                                                ? 'جواب دیا گیا'
                                                : 'Sent')
                                            : (widget.isUrdu
                                                ? 'قبول کریں'
                                                : 'Accept'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              _buildMyQuoteActions(featured, onDark: true),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 12),

                    // Remaining Open Jobs
                    ...rest.map((job) {
                      final km = haversineKm(w.lat, w.lng, job.lat, job.lng);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(15),
                        decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    '$km km · ${zoneLabel(job.neighborhoodId, widget.isUrdu)}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: ProTheme.brandTeal,
                                      fontFeatures: ProTheme.tabular,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ProTheme.brandTeal
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    widget.isUrdu
                                        ? 'معائنے کے بعد قیمت'
                                        : 'No advance price',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? const Color(0xFF5EEAD4)
                                          : const Color(0xFF0F766E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            if (job.directWorkerId == w.id) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: ProTheme.amber,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'DIRECT REQUEST',
                                  style: TextStyle(
                                    color: ProTheme.obsidian,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            Text(
                              isUrdu ? job.titleUr : job.titleEn,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            InkWell(
                              onTap: () => _openCustomerProfileSheet(job),
                              child: Row(
                                children: [
                                  const Icon(Icons.person_outline_rounded,
                                      size: 14, color: ProTheme.brandTeal),
                                  const SizedBox(width: 5),
                                  Expanded(
                                    child: Text(
                                      '${job.customerName} · ${job.addressNote}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const Text(
                                    'Profile',
                                    style: TextStyle(
                                      color: ProTheme.brandTeal,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              job.description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: ProTheme.inkMuted,
                              ),
                            ),
                            if (job.voiceNoteUrl != null &&
                                job.voiceNoteUrl!.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  foregroundColor: ProTheme.brandTeal,
                                ),
                                onPressed: () => _playCustomerVoice(job),
                                icon: Icon(
                                  _playingJobId == job.id
                                      ? Icons.stop_circle_outlined
                                      : Icons.play_circle_outline_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _playingJobId == job.id
                                      ? 'Stop voice note'
                                      : 'Play voice note',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                            if (job.photoUrls.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              SizedBox(
                                height: 60,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: job.photoUrls.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (ctx, idx) =>
                                      FutureBuilder<String?>(
                                    future: ProSupabaseService.instance
                                        .resolveJobMediaUrl(job.photoUrls[idx]),
                                    builder: (ctx, imgSnap) {
                                      final url = imgSnap.data;
                                      return Container(
                                        width: 60,
                                        height: 60,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: ProTheme.mutedSurface,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: url != null
                                            ? Image.network(url,
                                                fit: BoxFit.cover)
                                            : const Icon(Icons.image_outlined,
                                                size: 18,
                                                color: ProTheme.inkMuted),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _openJobChat(job),
                                  icon: const Icon(
                                      Icons.chat_bubble_outline_rounded,
                                      size: 16),
                                  label: const Text('Chat'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 48),
                                  ),
                                  onPressed:
                                      _respondedJobIds.contains(job.id)
                                          ? null
                                          : () => _respondNoPrice(job, false),
                                  child: Text(
                                    widget.isUrdu ? 'رد' : 'Decline',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F766E),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 48),
                                    ),
                                    onPressed:
                                        _respondedJobIds.contains(job.id)
                                            ? null
                                            : () => _respondNoPrice(job, true),
                                    child: Text(
                                      _respondedJobIds.contains(job.id)
                                          ? (widget.isUrdu
                                              ? 'جواب دیا گیا'
                                              : 'Sent')
                                          : (widget.isUrdu
                                              ? 'قبول کریں'
                                              : 'Accept'),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                                ],
                              ),
                              _buildMyQuoteActions(job),
                            ],
                        ),
                      );
                    }),
                  ],
                  if (_quoteHistory.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    Text(
                      'Quote History (read-only)',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._quoteHistory.map((q) {
                      final status = (q['status'] ?? '').toString();
                      final byRole = (q['cancelled_by_role'] ?? '').toString();
                      final statusLabel = byRole.isNotEmpty &&
                              (status == 'cancelled' ||
                                  status == 'withdrawn' ||
                                  status == 'deleted')
                          ? '${status.toUpperCase()} by $byRole'
                          : status.toUpperCase();
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: ProTheme.cardDecoration(),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${q['job_title'] ?? 'Repair'} · ${q['customer_name'] ?? 'Customer'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'PKR ${q['total_pkr'] ?? 0} · $statusLabel',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
