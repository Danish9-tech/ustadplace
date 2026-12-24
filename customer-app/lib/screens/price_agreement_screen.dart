import 'package:flutter/material.dart';
import '../models/prd_models.dart';
import '../services/prd_service.dart';
import '../theme/ustad_theme.dart';
import '../widgets/figma_ui.dart';

/// PRD v1.1 — C08: Explicit Price Agreement Approval Screen.
/// Reading this screen never counts as agreement. Customer must tap
/// "Agree and Allow Work to Start" or "Discuss Again".
class PriceAgreementScreen extends StatefulWidget {
  final String jobId;
  final String technicianName;
  final String tradeLabel;

  const PriceAgreementScreen({
    super.key,
    required this.jobId,
    required this.technicianName,
    required this.tradeLabel,
  });

  @override
  State<PriceAgreementScreen> createState() => _PriceAgreementScreenState();
}

class _PriceAgreementScreenState extends State<PriceAgreementScreen> {
  List<PriceAgreementModel> _agreements = const [];
  bool _loading = true;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final rows =
        await CustomerPrdService.instance.fetchPriceAgreements(widget.jobId);
    if (!mounted) return;
    setState(() {
      _agreements = rows;
      _loading = false;
    });
  }

  Future<void> _respond(PriceAgreementModel ag, bool accept) async {
    setState(() => _submitting = true);
    final res = await CustomerPrdService.instance.respondToPriceAgreement(
      agreementId: ag.id,
      accept: accept,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not update agreement.')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          accept
              ? 'Price approved. Work can now begin.'
              : 'Marked for discussion. Technician can send a revised price.',
        ),
      ),
    );
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final latest = _agreements.isNotEmpty ? _agreements.first : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Price agreement')),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : latest == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: FigmaLayeredCard(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const FigmaIconBadge(
                              icon: Icons.handshake_outlined,
                              color: UstadTheme.brandTeal,
                              size: 56,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Waiting for agreed price',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'After inspecting the problem, ${widget.technicianName} will send the agreed price and scope here for your approval.',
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
                              borderColor: latest.status == 'pending'
                                  ? UstadTheme.amber.withValues(alpha: 0.55)
                                  : latest.status == 'accepted'
                                      ? UstadTheme.emerald
                                          .withValues(alpha: 0.55)
                                      : null,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const FigmaIconBadge(
                                        icon: Icons.verified_user_outlined,
                                        color: UstadTheme.brandTeal,
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              widget.technicianName,
                                              style: theme.textTheme.titleMedium
                                                  ?.copyWith(
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                            Text(
                                              '${widget.tradeLabel} · Rev #${latest.revisionNumber}',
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
                                      _statusPill(latest.status),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  const FigmaPerforatedDivider(),
                                  const SizedBox(height: 16),
                                  Text(
                                    'Agreed work scope',
                                    style: theme.textTheme.labelMedium?.copyWith(
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : UstadTheme.slateMuted,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    latest.scope,
                                    style: theme.textTheme.bodyLarge?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      height: 1.4,
                                    ),
                                  ),
                                  if ((latest.explanation ?? '').isNotEmpty) ...[
                                    const SizedBox(height: 10),
                                    Text(
                                      latest.explanation!,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: isDark
                                            ? const Color(0xFF94A3B8)
                                            : UstadTheme.slateMuted,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 16),
                                  _amountRow('Repair & labour', latest.laborPkr),
                                  const SizedBox(height: 8),
                                  _amountRow('Materials / parts',
                                      latest.materialsPkr),
                                  if (latest.otherPkr > 0) ...[
                                    const SizedBox(height: 8),
                                    _amountRow('Other approved', latest.otherPkr),
                                  ],
                                  const SizedBox(height: 14),
                                  const Divider(height: 1),
                                  const SizedBox(height: 14),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Agreed total',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'PKR ${latest.totalPkr}',
                                        style: theme.textTheme.headlineSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: UstadTheme.tabular,
                                          color: isDark
                                              ? UstadTheme.emerald
                                              : UstadTheme.brandInk,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_agreements.length > 1) ...[
                              const SizedBox(height: 20),
                              const FigmaSectionTitle(
                                title: 'Previous revisions',
                                subtitle:
                                    'All earlier agreements stay permanently recorded.',
                              ),
                              const SizedBox(height: 10),
                              ..._agreements.skip(1).map(
                                    (rev) => Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: FigmaLayeredCard(
                                        elevated: false,
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'Rev #${rev.revisionNumber} · PKR ${rev.totalPkr}',
                                                    style: theme
                                                        .textTheme.titleSmall
                                                        ?.copyWith(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontFeatures:
                                                          UstadTheme.tabular,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    rev.scope,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: theme
                                                        .textTheme.bodySmall,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            _statusPill(rev.status),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                            ],
                          ],
                        ),
                      ),
                      if (latest.status == 'pending')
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
                                onTap: _submitting
                                    ? null
                                    : () => _respond(latest, true),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: FilledButton.icon(
                                    onPressed: _submitting
                                        ? null
                                        : () => _respond(latest, true),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: UstadTheme.brandTeal,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size.fromHeight(52),
                                    ),
                                    icon: const Icon(Icons.check_circle_outline),
                                    label: const Text(
                                      'Agree and Allow Work to Start',
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _submitting
                                      ? null
                                      : () => _respond(latest, false),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size.fromHeight(48),
                                  ),
                                  icon: const Icon(Icons.forum_outlined),
                                  label: const Text('Discuss Again'),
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

  Widget _amountRow(String label, int amount) {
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

  Widget _statusPill(String status) {
    switch (status) {
      case 'accepted':
        return const FigmaStatusPill(
          label: 'Accepted',
          accent: UstadTheme.emerald,
          icon: Icons.check_circle_outline,
        );
      case 'rejected':
        return const FigmaStatusPill(
          label: 'Discussing',
          accent: UstadTheme.crimson,
          icon: Icons.replay,
        );
      case 'revised':
        return const FigmaStatusPill(
          label: 'Revised',
          accent: UstadTheme.slateMuted,
          icon: Icons.history,
        );
      default:
        return const FigmaStatusPill(
          label: 'Pending',
          accent: UstadTheme.amber,
          icon: Icons.schedule,
        );
    }
  }
}
