import 'package:flutter/material.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'active_job_screen.dart';
import 'job_chat_screen.dart';

class LiveBiddingScreen extends StatefulWidget {
  final JobRequest job;

  const LiveBiddingScreen({super.key, required this.job});

  @override
  State<LiveBiddingScreen> createState() => _LiveBiddingScreenState();
}

class _LiveBiddingScreenState extends State<LiveBiddingScreen> {
  String _sortMode = 'Best match'; // Best match | Lowest price | Fastest
  final Set<String> _hiddenQuoteIds = <String>{};
  final Set<String> _hiddenBidIds = <String>{};

  Future<void> _confirmCancelOrDeleteQuote({
    required String id,
    required bool isQuotation,
    required String action,
  }) async {
    final isDelete = action == 'delete';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isDelete ? 'Delete quote?' : 'Cancel quote?'),
        content: Text(
          isDelete
              ? 'This quote will be removed from active comparison and kept read-only in Job History.'
              : 'This quote will be cancelled and moved to Job History. The technician will not be accepted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: UstadTheme.crimson),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(isDelete ? 'Delete' : 'Cancel Quote'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() {
      if (isQuotation) {
        _hiddenQuoteIds.add(id);
      } else {
        _hiddenBidIds.add(id);
      }
    });

    final res = isQuotation
        ? await CustomerSupabaseService.instance.cancelOrDeleteQuotation(
            quotationId: id,
            action: action,
          )
        : await CustomerSupabaseService.instance.cancelOrDeleteBid(
            bidId: id,
            action: action,
          );
    if (!mounted) return;
    if (!res.ok) {
      setState(() {
        if (isQuotation) {
          _hiddenQuoteIds.remove(id);
        } else {
          _hiddenBidIds.remove(id);
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not update quote.')),
      );
      return;
    }
    setState(() => _refreshTick += 1);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isDelete
              ? 'Quote deleted and saved in Job History.'
              : 'Quote cancelled and moved to Job History.',
        ),
      ),
    );
  }
  int _refreshTick = 0;

  JobRequest get job => widget.job;

  Future<void> _openChat({
    required String technicianId,
    required String technicianName,
  }) async {
    final thread = await CustomerSupabaseService.instance.getOrCreateChatThread(
      jobId: job.id,
      technicianId: technicianId,
      technicianName: technicianName,
    );
    if (!mounted || thread == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobChatScreen(
          thread: thread,
          peerName: technicianName,
          jobTitle: job.titleEn,
        ),
      ),
    );
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'UP';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  Widget _priceRow(String label, int amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: bold ? 14 : 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
              color: bold ? UstadTheme.brandInk : UstadTheme.slateMuted,
            ),
          ),
          Text(
            'PKR $amount',
            style: TextStyle(
              fontSize: bold ? 16 : 12,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: bold ? UstadTheme.brandInk : const Color(0xFF334155),
              fontFeatures: UstadTheme.tabular,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Compare quotes'),
        actions: [
          TextButton(
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Cancel Repair Request?'),
                  content: const Text(
                    'Nearby technicians will stop seeing this open request.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Keep Open'),
                    ),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: UstadTheme.crimson,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Cancel Request'),
                    ),
                  ],
                ),
              );
              if (confirm != true || !context.mounted) return;
              final res =
                  await CustomerSupabaseService.instance.cancelJob(job.id);
              if (!context.mounted) return;
              if (res.ok) {
                Navigator.of(context).pop(true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res.error ?? 'Could not cancel request.'),
                  ),
                );
              }
            },
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: UstadTheme.crimson,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: StreamBuilder<List<JobQuotation>>(
            key: ValueKey('quotes-${job.id}-$_refreshTick'),
            stream: CustomerSupabaseService.instance.watchJobQuotations(job.id),
            builder: (context, qSnap) {
              final rawQuotes = (qSnap.data ?? const [])
                  .where((q) =>
                      !_hiddenQuoteIds.contains(q.id) &&
                      q.status != 'withdrawn' &&
                      q.status != 'rejected' &&
                      q.status != 'cancelled' &&
                      q.status != 'deleted')
                  .toList();

              final quotes = [...rawQuotes];
              if (_sortMode == 'Lowest price') {
                quotes.sort((a, b) => a.totalPkr.compareTo(b.totalPkr));
              } else if (_sortMode == 'Fastest') {
                quotes.sort((a, b) => a.createdAt.compareTo(b.createdAt));
              } else {
                quotes.sort((a, b) =>
                    b.technicianRating.compareTo(a.technicianRating));
              }

              return StreamBuilder<List<JobBid>>(
                stream: CustomerSupabaseService.instance.watchJobBids(job.id),
                builder: (context, bSnap) {
                  final legacyBids = (bSnap.data ?? const [])
                      .where((b) =>
                          !_hiddenBidIds.contains(b.id) &&
                          b.status != 'declined' &&
                          b.status != 'withdrawn' &&
                          b.status != 'rejected' &&
                          b.status != 'cancelled' &&
                          b.status != 'deleted')
                      .toList();
                  final totalQuotesCount =
                      quotes.isNotEmpty ? quotes.length : legacyBids.length;

                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      if (job.zeroOnlineFlagged) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: const Color(0xFFFCD34D),
                            ),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  size: 18, color: Color(0xFF92400E)),
                              SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'No technicians are online in this category right now. UstadPlace Admin has been alerted to arrange a verified technician for you.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF78350F),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // Dark #0F172A Job Summary Banner with Amber count pill
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: UstadTheme.brandInk,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    job.trade.labelEn.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF5EEAD4),
                                      letterSpacing: 1.0,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    job.titleEn,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: UstadTheme.amber,
                                borderRadius: BorderRadius.circular(
                                    UstadTheme.pillRadius),
                              ),
                              child: Text(
                                '$totalQuotesCount quote${totalQuotesCount == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  color: UstadTheme.brandInk,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 12,
                                  fontFeatures: UstadTheme.tabular,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (quotes.isNotEmpty) ...[
                      // Filter pills
                      Wrap(
                        spacing: 8,
                        children: [
                          'Best match',
                          'Lowest price',
                          'Fastest',
                        ].map((mode) {
                          final selected = _sortMode == mode;
                          return ChoiceChip(
                            label: Text(mode),
                            selected: selected,
                            selectedColor: UstadTheme.brandInk,
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : UstadTheme.brandInk,
                              fontWeight: FontWeight.w700,
                            ),
                            onSelected: (_) => setState(() => _sortMode = mode),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      ],

                      // Private Chat Threads strip
                      StreamBuilder<List<ChatThread>>(
                        stream: CustomerSupabaseService.instance
                            .watchJobChatThreads(job.id),
                        builder: (context, threadSnap) {
                          final threads = threadSnap.data ?? const [];
                          if (threads.isEmpty) return const SizedBox.shrink();
                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration:
                                UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Private Voice & Text Threads',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: threads.map((t) {
                                    final label = t.technicianName ??
                                        'Ustad ${t.technicianId.substring(0, 6)}';
                                    return ActionChip(
                                      avatar: const Icon(
                                          Icons.mic_none_rounded,
                                          size: 16),
                                      label: Text(label),
                                      onPressed: () =>
                                          Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) => JobChatScreen(
                                            thread: t,
                                            peerName: label,
                                            jobTitle: job.titleEn,
                                          ),
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          );
                        },
                      ),

                      if (quotes.isEmpty && legacyBids.isEmpty) ...[
              if (job.zeroOnlineFlagged)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Center(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(140, 48),
                      ),
                      onPressed: () => setState(() => _refreshTick++),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Check again'),
                    ),
                  ),
                )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 44),
                            decoration: UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                            child: Column(
                              children: [
                                const CircularProgressIndicator(
                                  color: UstadTheme.brandTeal,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Sharing "${job.titleEn}" with nearby online ${job.trade.labelEn}s...',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Multiple verified Ustads receive your request simultaneously and can chat or send itemized quotes.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: UstadTheme.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],

                      ...quotes.map((q) {
                        final techName = q.technicianName ?? 'Verified Ustad';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(16),
                          decoration: UstadTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 21,
                                    backgroundColor: UstadTheme.brandInk,
                                    child: Text(
                                      _initials(techName),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                techName,
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(
                                              Icons.verified_rounded,
                                              color: UstadTheme.emerald,
                                              size: 16,
                                            ),
                                          ],
                                        ),
                                        Text(
                                          '${job.trade.labelEn} · ★ ${q.technicianRating.toStringAsFixed(1)} · ${q.technicianCompletedJobs} jobs',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: UstadTheme.slateMuted,
                                            fontFeatures: UstadTheme.tabular,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'PKR ${q.totalPkr}',
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.w900,
                                          color: UstadTheme.brandInk,
                                          fontFeatures: UstadTheme.tabular,
                                        ),
                                      ),
                                      const Text(
                                        'Fixed price',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: UstadTheme.slateMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 3),
                                decoration: BoxDecoration(
                                  color: UstadTheme.onlineSoftBg,
                                  borderRadius: BorderRadius.circular(
                                      UstadTheme.pillRadius),
                                ),
                                child: Text(
                                  _sortMode,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: UstadTheme.emeraldDark,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                      color: UstadTheme.borderHairline),
                                ),
                                child: Column(
                                  children: [
                                    _priceRow('Labor', q.laborPkr),
                                    _priceRow('Parts', q.partsPkr),
                                    _priceRow('Additional', q.additionalPkr),
                                    const Divider(height: 12),
                                    _priceRow('Total PKR', q.totalPkr,
                                        bold: true),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Work Scope: ${q.workScope}',
                                style: const TextStyle(fontSize: 13),
                              ),
                              if (q.warrantyTerms != null &&
                                  q.warrantyTerms!.trim().isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: UstadTheme.amberSoftBg,
                                    borderRadius: BorderRadius.circular(
                                        UstadTheme.pillRadius),
                                  ),
                                  child: Text(
                                    'Warranty: ${q.warrantyTerms}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: UstadTheme.amberInk,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: () => _openChat(
                                        technicianId: q.technicianId,
                                        technicianName: techName,
                                      ),
                                      icon: const Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        size: 16,
                                      ),
                                      label: const Text('Chat'),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: FilledButton(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: UstadTheme.brandTeal,
                                      ),
                                      onPressed: () async {
                                        try {
                                          final pin =
                                              await CustomerSupabaseService
                                                  .instance
                                                  .acceptQuotation(
                                            jobId: job.id,
                                            quotationId: q.id,
                                            technicianId: q.technicianId,
                                            totalPkr: q.totalPkr,
                                          );
                                          if (!context.mounted) return;
                                          Navigator.of(context).pushReplacement(
                                            MaterialPageRoute(
                                              builder: (_) => ActiveJobScreen(
                                                jobId: job.id,
                                                workerId: q.technicianId,
                                                agreedPkr: q.totalPkr,
                                                startPin: pin ?? '4829',
                                              ),
                                            ),
                                          );
                                        } catch (e) {
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Could not confirm quotation: $e',
                                              ),
                                            ),
                                          );
                                        }
                                      },
                                      child: const Text(
                                        'Accept quote',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: UstadTheme.crimson,
                                      minimumSize: const Size(48, 40),
                                    ),
                                    onPressed: () =>
                                        _confirmCancelOrDeleteQuote(
                                      id: q.id,
                                      isQuotation: true,
                                      action: 'cancel',
                                    ),
                                    icon: const Icon(Icons.close_rounded,
                                        size: 16),
                                    label: const Text('Cancel quote'),
                                  ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      foregroundColor: UstadTheme.slateMuted,
                                      minimumSize: const Size(48, 40),
                                    ),
                                    onPressed: () =>
                                        _confirmCancelOrDeleteQuote(
                                      id: q.id,
                                      isQuotation: true,
                                      action: 'delete',
                                    ),
                                    icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 16),
                                    label: const Text('Delete'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      }),

                      if (legacyBids.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        const Text(
                          'Quick Responses',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: UstadTheme.slateMuted,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...legacyBids.map(
                          (bid) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration:
                                UstadTheme.cardDecoration(elevated: false, color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      formatPkr(bid.amountPkr),
                                      style: const TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w900,
                                        fontFeatures: UstadTheme.tabular,
                                      ),
                                    ),
                                    Chip(label: Text('${bid.etaMinutes} min')),
                                  ],
                                ),
                                if (bid.note != null &&
                                    bid.note!.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(bid.note!),
                                ],
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: () => _openChat(
                                          technicianId: bid.workerId,
                                          technicianName: 'Verified Ustad',
                                        ),
                                        icon: const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Chat'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: UstadTheme.brandTeal,
                                        ),
                                        onPressed: () async {
                                          try {
                                            final pin =
                                                await CustomerSupabaseService
                                                    .instance
                                                    .acceptBid(
                                              jobId: job.id,
                                              bidId: bid.id,
                                            );
                                            if (!context.mounted) return;
                                            Navigator.of(context)
                                                .pushReplacement(
                                              MaterialPageRoute(
                                                builder: (_) => ActiveJobScreen(
                                                  jobId: job.id,
                                                  workerId: bid.workerId,
                                                  agreedPkr: bid.amountPkr,
                                                  startPin: pin ?? '4829',
                                                ),
                                              ),
                                            );
                                          } catch (e) {
                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              SnackBar(
                                                content: Text(
                                                  'Could not accept bid: $e',
                                                ),
                                              ),
                                            );
                                          }
                                        },
                                        child: const Text('Accept quote'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: UstadTheme.crimson,
                                        minimumSize: const Size(48, 40),
                                      ),
                                      onPressed: () =>
                                          _confirmCancelOrDeleteQuote(
                                        id: bid.id,
                                        isQuotation: false,
                                        action: 'cancel',
                                      ),
                                      icon: const Icon(Icons.close_rounded,
                                          size: 16),
                                      label: const Text('Cancel quote'),
                                    ),
                                    TextButton.icon(
                                      style: TextButton.styleFrom(
                                        foregroundColor: UstadTheme.slateMuted,
                                        minimumSize: const Size(48, 40),
                                      ),
                                      onPressed: () =>
                                          _confirmCancelOrDeleteQuote(
                                        id: bid.id,
                                        isQuotation: false,
                                        action: 'delete',
                                      ),
                                      icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 16),
                                      label: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),
                      const Text(
                        'Pay only after the job is done. Any extra work needs your approval in the app first.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: UstadTheme.slateMuted,
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}
