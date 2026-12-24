import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/prd_models.dart';
import '../services/prd_service.dart';
import '../theme/ustad_theme.dart';
import '../widgets/figma_ui.dart';
import 'final_receipt_screen.dart';

/// PRD v1.1 — C13: Permanent Customer Receipt History.
class ReceiptHistoryScreen extends StatefulWidget {
  const ReceiptHistoryScreen({super.key});

  @override
  State<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends State<ReceiptHistoryScreen> {
  List<JobReceiptModel> _receipts = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows = await CustomerPrdService.instance.fetchMyReceipts();
    if (!mounted) return;
    setState(() {
      _receipts = rows;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Receipt history')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _load,
                child: _receipts.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(24),
                        children: [
                          const SizedBox(height: 48),
                          FigmaLayeredCard(
                            child: Column(
                              children: [
                                const FigmaIconBadge(
                                  icon: Icons.receipt_long_outlined,
                                  color: UstadTheme.brandTeal,
                                  size: 56,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No receipts yet',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Every completed service bill generates a permanent digital receipt stored right here.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : UstadTheme.slateMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _receipts.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final r = _receipts[idx];
                          final accent = r.receiptStatus == 'finalized'
                              ? UstadTheme.emerald
                              : r.receiptStatus == 'disputed'
                                  ? UstadTheme.crimson
                                  : UstadTheme.amber;
                          return FigmaPressScale(
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => FinalReceiptScreen(
                                  jobId: r.jobId,
                                  technicianName: 'Verified Ustad',
                                ),
                              ),
                            ),
                            child: FigmaLayeredCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      FigmaIconBadge(
                                        icon: Icons.receipt_outlined,
                                        color: accent,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              r.receiptNumber,
                                              style: theme.textTheme.titleSmall
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                                fontFeatures:
                                                    UstadTheme.tabular,
                                              ),
                                            ),
                                            Text(
                                              r.category,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                color: isDark
                                                    ? const Color(0xFF94A3B8)
                                                    : UstadTheme.slateMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Text(
                                        'PKR ${r.totalPkr}',
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: UstadTheme.tabular,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    r.workPerformed,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      FigmaStatusPill(
                                        label: r.receiptStatus,
                                        accent: accent,
                                        icon: Icons.verified_outlined,
                                      ),
                                      IconButton(
                                        tooltip: 'Share receipt',
                                        onPressed: () =>
                                            Share.share(r.toShareText()),
                                        icon: const Icon(
                                          Icons.share_outlined,
                                          size: 20,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
      ),
    );
  }
}
