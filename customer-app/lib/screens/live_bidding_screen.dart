import 'package:flutter/material.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'active_job_screen.dart';

class LiveBiddingScreen extends StatelessWidget {
  final JobRequest job;

  const LiveBiddingScreen({super.key, required this.job});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Live PKR Bidding Room'),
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
      body: StreamBuilder<List<JobBid>>(
        stream: CustomerSupabaseService.instance.watchJobBids(job.id),
        builder: (context, snapshot) {
          final bids = (snapshot.data ?? [])
              .where((b) => b.status != 'declined')
              .toList();

          if (bids.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: UstadTheme.emerald),
                    const SizedBox(height: 16),
                    Text(
                      'Broadcasting "${job.titleEn}" to verified ${job.trade.labelEn}s...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '10s sequential dispatch rings nearby online Ustads automatically.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: bids.length,
            itemBuilder: (ctx, i) {
              final bid = bids[i];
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
                            formatPkr(bid.amountPkr),
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: UstadTheme.amber,
                            ),
                          ),
                          Chip(label: Text('${bid.etaMinutes} min ETA')),
                        ],
                      ),
                      if (bid.note != null && bid.note!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(bid.note!),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () =>
                                  CustomerSupabaseService.instance.declineBid(bid.id),
                              child: const Text('Decline'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: UstadTheme.emeraldDark,
                              ),
                              onPressed: () async {
                                try {
                                  final pin = await CustomerSupabaseService
                                      .instance
                                      .acceptBid(jobId: job.id, bidId: bid.id);
                                  if (!context.mounted) return;
                                  Navigator.of(context).pushReplacement(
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
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Could not accept bid: $e'),
                                    ),
                                  );
                                }
                              },
                              child: const Text(
                                'Accept Bid',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
