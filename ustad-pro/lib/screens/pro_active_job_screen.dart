import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProActiveJobScreen extends StatefulWidget {
  final ProJobItem? job;
  final bool isUrdu;
  final VoidCallback? onJobChanged;

  const ProActiveJobScreen({
    super.key,
    this.job,
    this.isUrdu = false,
    this.onJobChanged,
  });

  @override
  State<ProActiveJobScreen> createState() => _ProActiveJobScreenState();
}

class _ProActiveJobScreenState extends State<ProActiveJobScreen> {
  final TextEditingController _pinCtrl = TextEditingController();
  bool _verifying = false;
  bool _completing = false;
  String _reportedPaymentStatus = 'paid';

  Future<void> _openExtraWorkDialog(ProJobItem job) async {
    final descCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    String? err;
    bool saving = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text(
            'Request Extra Work',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Customer must approve any extra scope or price change before extra charges apply.',
                style: TextStyle(fontSize: 12, color: ProTheme.inkMuted),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Additional work / parts description',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Additional Amount (PKR)',
                  border: OutlineInputBorder(),
                ),
              ),
              if (err != null) ...[
                const SizedBox(height: 8),
                Text(
                  err!,
                  style: const TextStyle(color: ProTheme.crimson, fontSize: 12),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      final desc = descCtrl.text.trim();
                      final amt = int.tryParse(amountCtrl.text.trim()) ?? 0;
                      if (desc.isEmpty || amt <= 0) {
                        setModalState(() =>
                            err = 'Enter a description and positive PKR amount.');
                        return;
                      }
                      setModalState(() {
                        saving = true;
                        err = null;
                      });
                      final res = await ProSupabaseService.instance
                          .submitExtraWorkRequest(
                        jobId: job.id,
                        description: desc,
                        additionalPkr: amt,
                      );
                      if (!ctx.mounted) return;
                      if (res.ok) {
                        Navigator.of(ctx).pop();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Extra work request sent for customer approval.',
                              ),
                            ),
                          );
                        }
                      } else {
                        setModalState(() {
                          saving = false;
                          err = res.error ?? 'Could not submit request.';
                        });
                      }
                    },
              child: Text(saving ? 'Sending...' : 'Send Request'),
            ),
          ],
        ),
      ),
    );
    descCtrl.dispose();
    amountCtrl.dispose();
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    if (job == null) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No active job assigned right now. Place bids on Live Jobs to get started.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final pinVerified = job.pinVerifiedAt != null || job.workerProgressPct >= 75;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: ProTheme.obsidian,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ProTheme.emerald.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      pinVerified ? 'WORK IN PROGRESS' : 'EN ROUTE TO CUSTOMER',
                      style: const TextStyle(
                        color: ProTheme.emerald,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    'PKR ${job.offerPricePkr ?? 1200}',
                    style: const TextStyle(
                      color: ProTheme.amber,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      fontFeatures: ProTheme.tabular,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Builder(
                builder: (_) {
                  final activeStep = job.status == 'completed'
                      ? 4
                      : job.workerProgressPct >= 75
                          ? 3
                          : job.workerProgressPct >= 50
                              ? 2
                              : job.workerProgressPct >= 25
                                  ? 1
                                  : 0;
                  const steps = [
                    'Confirmed',
                    'On Way',
                    'Arrived',
                    'Working',
                    'Done',
                  ];
                  return Column(
                    children: [
                      Row(
                        children: List.generate(steps.length, (i) {
                          final reached = i <= activeStep;
                          return Expanded(
                            child: Column(
                              children: [
                                Container(
                                  width: 20,
                                  height: 20,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: reached
                                        ? ProTheme.emerald
                                        : Colors.white12,
                                    border: Border.all(
                                      color: reached
                                          ? ProTheme.emerald
                                          : Colors.white30,
                                    ),
                                  ),
                                  child: Center(
                                    child: Icon(
                                      reached
                                          ? Icons.check_rounded
                                          : Icons.circle,
                                      size: reached ? 12 : 5,
                                      color: reached
                                          ? ProTheme.brandInk
                                          : Colors.white38,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  steps[i],
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: reached
                                        ? FontWeight.w800
                                        : FontWeight.w500,
                                    color: reached
                                        ? Colors.white
                                        : Colors.white54,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ((activeStep + 1) / steps.length)
                              .clamp(0.2, 1.0),
                          minHeight: 4,
                          color: ProTheme.emerald,
                          backgroundColor: Colors.white24,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(
                widget.isUrdu ? job.titleUr : job.titleEn,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${job.customerName} · ${job.addressNote}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white24),
                      ),
                      onPressed: () {
                        final uri = Uri.parse(
                          'https://www.google.com/maps/dir/?api=1&destination=${job.lat},${job.lng}',
                        );
                        launchUrl(uri, mode: LaunchMode.externalApplication);
                      },
                      icon: const Icon(Icons.navigation_rounded, size: 18),
                      label: const Text('Navigate'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: ProTheme.emerald,
                        side: const BorderSide(color: ProTheme.emeraldDark),
                      ),
                      onPressed: () {
                        final tel = job.customerPhone.replaceAll(RegExp(r'\s+'), '');
                        if (tel.isNotEmpty) {
                          launchUrl(Uri.parse('tel:$tel'));
                        }
                      },
                      icon: const Icon(Icons.call_rounded, size: 18),
                      label: const Text('Call'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Live Arrival Milestones',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: [25, 50, 75].map((pct) {
                    final active = job.workerProgressPct >= pct;
                    return ChoiceChip(
                      label: Text(
                        pct == 25
                            ? 'On Way (25%)'
                            : pct == 50
                                ? 'Arrived (50%)'
                                : 'Fixing (75%)',
                      ),
                      selected: active,
                      onSelected: (_) async {
                        await ProSupabaseService.instance
                            .updateJobProgress(job.id, pct);
                        widget.onJobChanged?.call();
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (ProConfig.enableStartPin) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        pinVerified
                            ? Icons.verified_rounded
                            : Icons.pin_rounded,
                        color:
                            pinVerified ? ProTheme.emeraldDark : ProTheme.amber,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          pinVerified
                              ? '4-Digit Start PIN Verified'
                              : 'Enter Customer 4-Digit Arrival PIN',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (ProSupabaseService.instance.isDemoMode && !pinVerified)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Sandbox Demo PIN: 4829',
                        style: TextStyle(
                          fontSize: 12,
                          color: ProTheme.emeraldDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  if (!pinVerified) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: '4-Digit Start PIN',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _verifying
                            ? null
                            : () async {
                                setState(() => _verifying = true);
                                final res = await ProSupabaseService.instance
                                    .verifyStartPin(
                                  jobId: job.id,
                                  pin: _pinCtrl.text,
                                );
                                if (!context.mounted) return;
                                setState(() => _verifying = false);
                                if (!res.ok) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        res.error ?? 'Invalid 4-digit PIN.',
                                      ),
                                    ),
                                  );
                                } else {
                                  widget.onJobChanged?.call();
                                }
                              },
                        child: Text(
                          _verifying ? 'Verifying...' : 'Verify Arrival PIN',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: () => _openExtraWorkDialog(job),
          icon: const Icon(Icons.add_circle_outline_rounded),
          label: const Text('Request Extra Work / Price Change'),
        ),
        const SizedBox(height: 14),
        const Text(
          'Report Direct Payment Received (PRO-09)',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          children: const [
            ('paid', 'Paid'),
            ('partially_paid', 'Partially Paid'),
            ('unpaid', 'Unpaid'),
          ].map((entry) {
            return ChoiceChip(
              label: Text(entry.$2),
              selected: _reportedPaymentStatus == entry.$1,
              onSelected: (_) =>
                  setState(() => _reportedPaymentStatus = entry.$1),
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: ProTheme.emeraldDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          onPressed: _completing
              ? null
              : () async {
                  setState(() => _completing = true);
                  final res = await ProSupabaseService.instance.completeJob(
                    job.id,
                    paymentStatus: _reportedPaymentStatus,
                  );
                  if (!context.mounted) return;
                  setState(() => _completing = false);
                  if (res.ok) {
                    widget.onJobChanged?.call();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Job Completed — Payment reported as $_reportedPaymentStatus (0% Cut).',
                        ),
                      ),
                    );
                  }
                },
          icon: const Icon(Icons.payments_rounded),
          label: Text(
            _completing
                ? 'Completing...'
                : 'Complete Job — Report "$_reportedPaymentStatus"',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
