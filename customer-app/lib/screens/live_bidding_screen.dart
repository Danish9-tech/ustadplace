import 'package:flutter/material.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'active_job_screen.dart';
import 'job_chat_screen.dart';

class LiveBiddingScreen extends StatelessWidget {
  final JobRequest job;

  const LiveBiddingScreen({super.key, required this.job});

  Future<void> _openChat(
    BuildContext context, {
    required String technicianId,
    required String technicianName,
  }) async {
    final thread = await CustomerSupabaseService.instance.getOrCreateChatThread(
      jobId: job.id,
      technicianId: technicianId,
      technicianName: technicianName,
    );
    if (!context.mounted || thread == null) return;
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
              color: bold ? const Color(0xFF0F172A) : const Color(0xFF64748B),
            ),
          ),
          Text(
            'PKR $amount',
            style: TextStyle(
              fontSize: bold ? 16 : 12,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: bold ? const Color(0xFF0F172A) : const Color(0xFF334155),
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('Quotes & Technician Chats'),
        actions: [
          TextButton.icon(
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
                Navigator.of(context).pop();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(res.error ?? 'Could not cancel request.'),
                  ),
                );
              }
            },
            icon: const Icon(Icons.close_rounded,
                size: 16, color: UstadTheme.crimson),
            label: const Text(
              'Cancel',
              style: TextStyle(
                color: UstadTheme.crimson,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Private Chat Threads strip
          StreamBuilder<List<ChatThread>>(
            stream: CustomerSupabaseService.instance.watchJobChatThreads(job.id),
            builder: (context, threadSnap) {
              final threads = threadSnap.data ?? const [];
              if (threads.isEmpty) return const SizedBox.shrink();
              return Container(
                margin: const EdgeInsets.only(bottom: 14),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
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
                        final label =
                            t.technicianName ?? 'Ustad ${t.technicianId.substring(0, 6)}';
                        return ActionChip(
                          avatar: const Icon(Icons.mic_none_rounded, size: 16),
                          label: Text(label),
                          onPressed: () => Navigator.of(context).push(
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

          // Structured Quotations (D-002)
          StreamBuilder<List<JobQuotation>>(
            stream: CustomerSupabaseService.instance.watchJobQuotations(job.id),
            builder: (context, qSnap) {
              final quotes = (qSnap.data ?? const [])
                  .where((q) => q.status != 'withdrawn' && q.status != 'rejected')
                  .toList();

              return StreamBuilder<List<JobBid>>(
                stream: CustomerSupabaseService.instance.watchJobBids(job.id),
                builder: (context, bSnap) {
                  final legacyBids = (bSnap.data ?? const [])
                      .where((b) => b.status != 'declined')
                      .toList();

                  if (quotes.isEmpty && legacyBids.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 48),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(
                            color: UstadTheme.emerald,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sharing "${job.titleEn}" with nearby online ${job.trade.labelEn}s...',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Multiple verified Ustads receive your request simultaneously and can chat or send itemized quotations.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (quotes.isNotEmpty) ...[
                        Text(
                          '${quotes.length} Structured Quotation${quotes.length == 1 ? '' : 's'}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...quotes.map((q) {
                          final techName = q.technicianName ??
                              'Verified Ustad';
                          final initials = techName
                              .trim()
                              .split(RegExp(r'\s+'))
                              .where((p) => p.isNotEmpty)
                              .take(2)
                              .map((p) => p[0].toUpperCase())
                              .join();
                          return Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(16),
                            decoration: UstadTheme.cardDecoration(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: UstadTheme.brandInk,
                                      child: Text(
                                        initials.isEmpty ? 'UP' : initials,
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
                                                  overflow:
                                                      TextOverflow.ellipsis,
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
                                            '★ ${q.technicianRating.toStringAsFixed(1)} · ${q.technicianCompletedJobs} jobs completed',
                                            style: const TextStyle(
                                              fontSize: 11.5,
                                              color: UstadTheme.slateMuted,
                                              fontFeatures: UstadTheme.tabular,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFECFDF5),
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        'PKR ${q.totalPkr}',
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF047857),
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      _priceRow('Labor', q.laborPkr),
                                      _priceRow('Parts / Materials', q.partsPkr),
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
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF334155),
                                  ),
                                ),
                                if (q.warrantyTerms != null &&
                                    q.warrantyTerms!.trim().isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFEF3C7),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Warranty: ${q.warrantyTerms}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF92400E),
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
                                          context,
                                          technicianId: q.technicianId,
                                          technicianName: techName,
                                        ),
                                        icon: const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Chat / Voice'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              const Color(0xFF0F172A),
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
                                            Navigator.of(context)
                                                .pushReplacement(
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
                                          'Confirm Quotation',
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
                          );
                        }),
                      ],
                      if (legacyBids.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const Text(
                          'Quick Responses',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...legacyBids.map(
                          (bid) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: const Color(0xFFE2E8F0)),
                            ),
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
                                        color: UstadTheme.amber,
                                      ),
                                    ),
                                    Chip(label: Text('${bid.etaMinutes} min ETA')),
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
                                          context,
                                          technicianId: bid.workerId,
                                          technicianName: 'Verified Ustad',
                                        ),
                                        icon: const Icon(
                                          Icons.chat_bubble_outline_rounded,
                                          size: 16,
                                        ),
                                        label: const Text('Chat / Voice'),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              UstadTheme.emeraldDark,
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
                                        child: const Text(
                                          'Accept Bid',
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
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
