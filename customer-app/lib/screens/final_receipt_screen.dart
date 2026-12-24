import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/prd_models.dart';
import '../services/prd_service.dart';
import '../theme/ustad_theme.dart';
import '../widgets/figma_ui.dart';

/// PRD v1.1 — C10 & C11: Immutable Digital Receipt + Completion Confirmation.
class FinalReceiptScreen extends StatefulWidget {
  final String jobId;
  final String technicianName;

  const FinalReceiptScreen({
    super.key,
    required this.jobId,
    required this.technicianName,
  });

  @override
  State<FinalReceiptScreen> createState() => _FinalReceiptScreenState();
}

class _FinalReceiptScreenState extends State<FinalReceiptScreen> {
  JobReceiptModel? _receipt;
  JobPaymentModel? _payment;
  bool _loading = true;
  bool _confirmCash = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final results = await Future.wait([
      CustomerPrdService.instance.fetchReceiptForJob(widget.jobId),
      CustomerPrdService.instance.fetchPaymentForJob(widget.jobId),
    ]);
    if (!mounted) return;
    setState(() {
      _receipt = results[0] as JobReceiptModel?;
      _payment = results[1] as JobPaymentModel?;
      _loading = false;
    });
  }

  Future<void> _confirmCompletion() async {
    setState(() => _submitting = true);
    final res = await CustomerPrdService.instance.confirmJobCompletion(
      jobId: widget.jobId,
      confirmCashPaid: _confirmCash,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not confirm completion.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Job completion confirmed. Receipt finalized.')),
    );
    await _load();
  }

  Future<void> _reportProblem() async {
    final descCtrl = TextEditingController();
    bool paymentDispute = false;
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(UstadTheme.sheetRadius),
        ),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            0,
            20,
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const FigmaSheetHandle(),
              Text(
                'Report a problem',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                'Your receipt will stay preserved and marked disputed for admin review.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Describe what went wrong',
                  hintText: 'Issue with repair or cash amount...',
                  errorMaxLines: 2,
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: paymentDispute,
                onChanged: (v) => setSheetState(() => paymentDispute = v),
                title: const Text('This also involves a cash payment dispute'),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: UstadTheme.crimson,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () {
                    if (descCtrl.text.trim().isEmpty) return;
                    Navigator.of(ctx).pop(true);
                  },
                  child: const Text('Submit Problem Report'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (submitted != true || !mounted) return;
    setState(() => _submitting = true);
    final res = await CustomerPrdService.instance.reportJobProblem(
      jobId: widget.jobId,
      description: descCtrl.text,
      paymentDispute: paymentDispute,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not submit report.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Problem reported. Marked for admin review.')),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final receipt = _receipt;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Final receipt'),
        actions: [
          if (receipt != null)
            IconButton(
              tooltip: 'Share receipt',
              onPressed: () => Share.share(receipt.toShareText()),
              icon: const Icon(Icons.share_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : receipt == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: FigmaLayeredCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const FigmaIconBadge(
                              icon: Icons.receipt_long_outlined,
                              color: UstadTheme.brandTeal,
                              size: 56,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Receipt not generated yet',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Once ${widget.technicianName} submits the final bill after finishing the repair, your permanent receipt will appear here.',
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
                    ),
                  )
                : Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            FigmaLayeredCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const FigmaIconBadge(
                                        icon: Icons.receipt_long,
                                        color: UstadTheme.emerald,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              receipt.receiptNumber,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w900,
                                                fontFeatures:
                                                    UstadTheme.tabular,
                                              ),
                                            ),
                                            Text(
                                              'Cash receipt · ${widget.technicianName}',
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
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      FigmaStatusPill(
                                        label:
                                            'Receipt: ${receipt.receiptStatus}',
                                        accent:
                                            receipt.receiptStatus == 'finalized'
                                                ? UstadTheme.emerald
                                                : receipt.receiptStatus ==
                                                        'disputed'
                                                    ? UstadTheme.crimson
                                                    : UstadTheme.amber,
                                        icon: Icons.verified_outlined,
                                      ),
                                      if (_payment != null)
                                        FigmaStatusPill(
                                          label: _payment!.readableLabel,
                                          accent: _payment!.paymentStatus ==
                                                  'customer_confirmed'
                                              ? UstadTheme.emerald
                                              : _payment!.paymentStatus ==
                                                      'disputed'
                                                  ? UstadTheme.crimson
                                                  : UstadTheme.brandTeal,
                                          icon: Icons.payments_outlined,
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const FigmaPerforatedDivider(),
                                  const SizedBox(height: 16),
                                  _detailBlock('Original problem',
                                      receipt.originalProblem),
                                  const SizedBox(height: 12),
                                  _detailBlock(
                                      'Work performed', receipt.workPerformed),
                                  const SizedBox(height: 16),
                                  const FigmaPerforatedDivider(),
                                  const SizedBox(height: 14),
                                  _chargeRow(
                                      'Labour charges', receipt.laborTotalPkr),
                                  const SizedBox(height: 8),
                                  _chargeRow('Material charges',
                                      receipt.materialsTotalPkr),
                                  if (receipt.otherTotalPkr > 0) ...[
                                    const SizedBox(height: 8),
                                    _chargeRow(
                                        'Other approved', receipt.otherTotalPkr),
                                  ],
                                  const SizedBox(height: 14),
                                  const Divider(height: 1),
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Total (Cash)',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'PKR ${receipt.totalPkr}',
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: UstadTheme.tabular,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (receipt.receiptStatus == 'generated') ...[
                              const SizedBox(height: 14),
                              FigmaLayeredCard(
                                elevated: false,
                                child: CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  value: _confirmCash,
                                  onChanged: (v) => setState(
                                    () => _confirmCash = v ?? true,
                                  ),
                                  title: const Text(
                                    'I confirm cash payment was handed over',
                                  ),
                                  subtitle: const Text(
                                    'Recorded separately from work completion.',
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (receipt.receiptStatus == 'generated')
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF111827)
                                : UstadTheme.surfaceCard,
                            border: Border(
                              top: BorderSide(
                                color: isDark
                                    ? const Color(0xFF27272A)
                                    : UstadTheme.borderHairline,
                              ),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FigmaPressScale(
                                onTap: _submitting ? null : _confirmCompletion,
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed:
                                        _submitting ? null : _confirmCompletion,
                                    style: FilledButton.styleFrom(
                                      backgroundColor: UstadTheme.emeraldDark,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(52),
                                    ),
                                    icon: const Icon(Icons.task_alt),
                                    label: const Text(
                                      'Confirm Work Completed',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _submitting ? null : _reportProblem,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: UstadTheme.crimson,
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                  icon: const Icon(Icons.flag_outlined),
                                  label: const Text('Report a Problem'),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
      ),
    );
  }

  Widget _detailBlock(String label, String value) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: isDark ? const Color(0xFF94A3B8) : UstadTheme.slateMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(value, style: theme.textTheme.bodyMedium),
      ],
    );
  }

  Widget _chargeRow(String label, int amount) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        Text(
          'PKR $amount',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: UstadTheme.tabular,
          ),
        ),
      ],
    );
  }
}
