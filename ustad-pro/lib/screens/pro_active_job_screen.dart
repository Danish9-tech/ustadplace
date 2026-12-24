import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_prd_service.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import '../widgets/easy_pro_ui.dart';
import 'agreed_price_sheet.dart';
import 'final_bill_screen.dart';
import 'pro_chat_screen.dart';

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

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _openChat(ProJobItem job) async {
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
        ),
      ),
    );
  }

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
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Additional Amount (PKR)',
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
              style: FilledButton.styleFrom(backgroundColor: ProTheme.brandTeal),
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
  Widget build(BuildContext context) {
    final job = widget.job;
    if (job == null) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'No active job assigned right now. Send quotes on open jobs to get started.',
              textAlign: TextAlign.center,
              style: TextStyle(color: ProTheme.inkMuted),
            ),
          ),
        ),
      );
    }

    final pinVerified = job.pinVerifiedAt != null || job.workerProgressPct >= 75;
    final activeStep = job.status == 'completed'
        ? 4
        : job.workerProgressPct >= 75
            ? 3
            : job.workerProgressPct >= 50
                ? 2
                : job.workerProgressPct >= 25
                    ? 1
                    : 0;
    const timeline = [
      ('Accepted', 'Customer confirmed your quotation'),
      ('On the way', 'Heading to customer location'),
      ('Arrived', 'Reached customer doorstep'),
      ('Working', 'Repair work underway'),
      ('Paid', 'Collect direct payment & complete'),
    ];

    final nextPct = activeStep == 0
        ? 25
        : activeStep == 1
            ? 50
            : activeStep == 2
                ? 75
                : null;
    final nextLabel = activeStep == 0
        ? 'Start travel (On the way)'
        : activeStep == 1
            ? 'Mark as arrived'
            : activeStep == 2
                ? 'Start working'
                : 'Complete job · PKR ${job.offerPricePkr ?? 1200}';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
          children: [
            // Header Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ProTheme.brandInk,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Active job',
                        style: TextStyle(
                          color: Color(0xFF5EEAD4),
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'PKR ${job.offerPricePkr ?? 1200}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          fontFeatures: ProTheme.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.isUrdu ? job.titleUr : job.titleEn,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${job.customerName} · ${job.addressNote}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Quick Action Row: Chat, Call, Map
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _openChat(job),
                    icon: const Icon(Icons.chat_bubble_outline_rounded,
                        size: 18),
                    label: const Text('Chat'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final tel =
                          job.customerPhone.replaceAll(RegExp(r'\s+'), '');
                      if (tel.isNotEmpty) {
                        launchUrl(Uri.parse('tel:$tel'));
                      }
                    },
                    icon: const Icon(Icons.call_outlined, size: 18),
                    label: const Text('Call'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final uri = Uri.parse(
                        'https://www.google.com/maps/dir/?api=1&destination=${job.lat},${job.lng}',
                      );
                      launchUrl(uri, mode: LaunchMode.externalApplication);
                    },
                    icon: const Icon(Icons.map_outlined, size: 18),
                    label: const Text('Map'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Visual 3-Step Active Job Bar (open-ui tactile stepper)
            EasyActiveJobStepper(
              progressPct: job.workerProgressPct,
              isUrdu: widget.isUrdu,
              onStepTap: (targetPct) async {
                await ProSupabaseService.instance
                    .updateJobProgress(job.id, targetPct);
                widget.onJobChanged?.call();
              },
            ),
            const SizedBox(height: 12),

            // PRD v1.1 Quick Actions: Agreed Price (T09) & Final Bill / Receipt (T11/T12)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      side: const BorderSide(color: ProTheme.brandTeal),
                      foregroundColor: ProTheme.brandTeal,
                    ),
                    onPressed: () async {
                      final sent = await AgreedPriceSheet.show(
                        context,
                        jobId: job.id,
                      );
                      if (sent && mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Agreed price sent for customer approval.',
                            ),
                          ),
                        );
                        widget.onJobChanged?.call();
                      }
                    },
                    icon: const Icon(Icons.handshake_outlined, size: 18),
                    label: Text(
                      widget.isUrdu ? 'طے شدہ قیمت' : 'Agreed price',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: const Color(0xFF0F766E),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () async {
                      final ag = await ProPrdService.instance
                          .fetchAcceptedAgreement(job.id);
                      if (!mounted) return;
                      if (ag == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Customer must accept an agreed price before final billing.',
                            ),
                          ),
                        );
                        return;
                      }
                      final submitted = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => FinalBillScreen(
                            jobId: job.id,
                            acceptedTotalPkr:
                                (ag['total_pkr'] as num?)?.toInt() ?? 0,
                            acceptedScope: (ag['scope'] ?? '').toString(),
                          ),
                        ),
                      );
                      if (submitted == true) {
                        widget.onJobChanged?.call();
                      }
                    },
                    icon: const Icon(Icons.receipt_long_outlined, size: 18),
                    label: Text(
                      widget.isUrdu ? 'حتمی بل' : 'Final bill',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Vertical Progress Timeline
            Container(
              padding: const EdgeInsets.all(16),
              decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Job progress',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800),
                      ),
                      TextButton.icon(
                        onPressed: () => _openExtraWorkDialog(job),
                        icon: const Icon(Icons.add_circle_outline_rounded,
                            size: 16),
                        label: const Text('Extra work'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...List.generate(timeline.length, (i) {
                    final reached = i <= activeStep;
                    final isLast = i == timeline.length - 1;
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Column(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: reached
                                    ? ProTheme.brandTeal
                                    : ProTheme.canvas,
                                border: Border.all(
                                  color: reached
                                      ? ProTheme.brandTeal
                                      : ProTheme.borderHairline,
                                  width: 1.5,
                                ),
                              ),
                              child: reached
                                  ? const Icon(Icons.check_rounded,
                                      size: 13, color: Colors.white)
                                  : null,
                            ),
                            if (!isLast)
                              Container(
                                width: 2,
                                height: 26,
                                color: i < activeStep
                                    ? ProTheme.brandTeal
                                    : ProTheme.borderHairline,
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  timeline[i].$1,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: reached
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                    color: reached
                                        ? ProTheme.brandInk
                                        : ProTheme.inkMuted,
                                  ),
                                ),
                                Text(
                                  timeline[i].$2,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: ProTheme.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Start PIN Gate (strictly behind ProConfig.enableStartPin)
            if (ProConfig.enableStartPin && !pinVerified) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter Customer 4-Digit Start PIN',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      decoration: const InputDecoration(
                        labelText: '4-Digit Start PIN',
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: ProTheme.brandInk,
                        ),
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
                        child: Text(_verifying ? 'Verifying...' : 'Verify PIN'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Cash Received / Direct Payment Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Cash received / Direct payment',
                        style: TextStyle(
                            fontSize: 14, fontWeight: FontWeight.w800),
                      ),
                      Text(
                        'PKR ${job.offerPricePkr ?? 1200}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: ProTheme.brandTeal,
                          fontFeatures: ProTheme.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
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
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Solid Teal Primary Bottom CTA
            SizedBox(
              height: 54,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ProTheme.brandTeal,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: _completing
                    ? null
                    : () async {
                        if (nextPct != null) {
                          await ProSupabaseService.instance
                              .updateJobProgress(job.id, nextPct);
                          widget.onJobChanged?.call();
                          return;
                        }
                        setState(() => _completing = true);
                        final res =
                            await ProSupabaseService.instance.completeJob(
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
                                'Job completed — Payment reported as $_reportedPaymentStatus.',
                              ),
                            ),
                          );
                        }
                      },
                child: Text(
                  _completing ? 'Completing...' : nextLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    fontFeatures: ProTheme.tabular,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
