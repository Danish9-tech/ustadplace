import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';

class ActiveJobScreen extends StatefulWidget {
  final String jobId;
  final String workerId;
  final int agreedPkr;
  final String startPin;

  const ActiveJobScreen({
    super.key,
    required this.jobId,
    required this.workerId,
    required this.agreedPkr,
    required this.startPin,
  });

  @override
  State<ActiveJobScreen> createState() => _ActiveJobScreenState();
}

class _ActiveJobScreenState extends State<ActiveJobScreen> {
  int _rating = 5;
  String _paymentMethod = 'cash';
  String _paymentStatus = 'paid';
  final TextEditingController _commentCtrl = TextEditingController(
    text: 'Clean work and arrived on time.',
  );
  bool _saving = false;
  AssignedWorkerContact? _workerContact;

  @override
  void initState() {
    super.initState();
    _loadContact();
  }

  Future<void> _loadContact() async {
    final c = await CustomerSupabaseService.instance
        .fetchAssignedWorkerContact(widget.jobId);
    if (mounted && c != null) {
      setState(() => _workerContact = c);
    }
  }

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Active Repair')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: UstadTheme.obsidian,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (AppConfig.enableStartPin) ...[
                  const Text(
                    '4-DIGIT ARRIVAL START PIN',
                    style: TextStyle(
                      color: UstadTheme.emerald,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.startPin,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      letterSpacing: 8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                ] else ...[
                  const Text(
                    'CONFIRMED QUOTATION TOTAL',
                    style: TextStyle(
                      color: UstadTheme.emerald,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'PKR ${widget.agreedPkr}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
                Text(
                  'Pay directly to technician after work (Cash, JazzCash, Easypaisa, or agreed method). UstadPlace does not hold funds.',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                StreamBuilder<JobRequest?>(
                  stream: CustomerSupabaseService.instance.watchJob(widget.jobId),
                  builder: (context, snap) {
                    final job = snap.data;
                    final pct = job?.workerProgressPct ?? 25;
                    final status = (job?.status ?? 'assigned').toLowerCase();
                    final activeStep = status == 'completed'
                        ? 4
                        : pct >= 75
                            ? 3
                            : pct >= 50
                                ? 2
                                : status == 'arriving' || pct >= 25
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(steps.length, (i) {
                            final reached = i <= activeStep;
                            return Expanded(
                              child: Column(
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: reached
                                          ? UstadTheme.emerald
                                          : Colors.white12,
                                      border: Border.all(
                                        color: reached
                                            ? UstadTheme.emerald
                                            : Colors.white30,
                                      ),
                                    ),
                                    child: Center(
                                      child: Icon(
                                        reached
                                            ? Icons.check_rounded
                                            : Icons.circle,
                                        size: reached ? 13 : 6,
                                        color: reached
                                            ? UstadTheme.brandInk
                                            : Colors.white38,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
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
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: ((activeStep + 1) / steps.length)
                                .clamp(0.2, 1.0),
                            minHeight: 5,
                            color: UstadTheme.emerald,
                            backgroundColor: Colors.white24,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
          if (_workerContact != null) ...[
            const SizedBox(height: 14),
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: ListTile(
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFECFDF5),
                  child: Icon(Icons.engineering_rounded,
                      color: UstadTheme.emeraldDark),
                ),
                title: Text(
                  _workerContact!.fullName,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(_workerContact!.phone.isNotEmpty
                    ? _workerContact!.phone
                    : 'Verified Technician'),
                trailing: _workerContact!.phone.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.call_rounded,
                            color: UstadTheme.emeraldDark),
                        onPressed: () {
                          launchUrl(
                            Uri.parse('tel:${_workerContact!.phone}'),
                          );
                        },
                      )
                    : null,
              ),
            ),
          ],
          const SizedBox(height: 14),
          // Extra-Work Scope/Price Change Approval (CUS-11)
          StreamBuilder<List<ExtraWorkRequest>>(
            stream: CustomerSupabaseService.instance
                .watchExtraWorkRequests(widget.jobId),
            builder: (context, ewSnap) {
              final requests = ewSnap.data ?? const [];
              if (requests.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: requests.map((req) {
                  final isPending = req.status == 'pending';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isPending
                          ? const Color(0xFFFFFBEB)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isPending
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isPending
                                  ? 'EXTRA WORK APPROVAL NEEDED'
                                  : 'EXTRA WORK · ${req.status.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isPending
                                    ? const Color(0xFF92400E)
                                    : const Color(0xFF64748B),
                              ),
                            ),
                            Text(
                              '+PKR ${req.additionalPkr}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          req.description,
                          style: const TextStyle(fontSize: 13),
                        ),
                        if (isPending) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () async {
                                    await CustomerSupabaseService.instance
                                        .respondExtraWorkRequest(
                                      requestId: req.id,
                                      status: 'rejected',
                                    );
                                  },
                                  child: const Text('Reject'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: UstadTheme.emeraldDark,
                                  ),
                                  onPressed: () async {
                                    await CustomerSupabaseService.instance
                                        .respondExtraWorkRequest(
                                      requestId: req.id,
                                      status: 'approved',
                                    );
                                  },
                                  child: const Text('Approve'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  );
                }).toList(),
              );
            },
          ),
          if (AppConfig.enableFamilySafetyCard) ...[
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(50)),
              onPressed: () {
                Share.share(
                  'UstadPlace Family Safety Card: A CNIC-verified technician (${_workerContact?.fullName ?? 'Verified Ustad'}) is arriving for our repair (${formatPkr(widget.agreedPkr)} agreed). Job Ref: ${widget.jobId}',
                );
              },
              icon: const Icon(Icons.shield_rounded,
                  color: UstadTheme.emeraldDark),
              label: const Text('Share WhatsApp Family Safety Card'),
            ),
            const SizedBox(height: 10),
          ],
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(46),
              foregroundColor: UstadTheme.crimson,
            ),
            onPressed: () async {
              final res = await CustomerSupabaseService.instance
                  .submitSupportTicket(
                category: 'sos',
                subject: 'Safety / Help requested on Job ${widget.jobId}',
                description: 'Customer tapped Safety SOS from ActiveJobScreen.',
                jobId: widget.jobId,
              );
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    res.ok
                        ? 'SOS alert sent to UstadPlace Operations Desk.'
                        : (res.error ?? 'Could not send SOS alert.'),
                  ),
                ),
              );
            },
            icon: const Icon(Icons.emergency_outlined),
            label: const Text('Report Safety / SOS Issue'),
          ),
          const SizedBox(height: 20),
          const Text(
            'Direct Payment Method & Status',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: const [
              ('cash', 'Cash'),
              ('jazzcash', 'JazzCash'),
              ('easypaisa', 'Easypaisa'),
              ('other', 'Other'),
            ].map((entry) {
              return ChoiceChip(
                label: Text(entry.$2),
                selected: _paymentMethod == entry.$1,
                onSelected: (_) => setState(() => _paymentMethod = entry.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: const [
              ('paid', 'Paid in Full'),
              ('partially_paid', 'Partially Paid'),
              ('disputed', 'Disputed'),
            ].map((entry) {
              final selected = _paymentStatus == entry.$1;
              return ChoiceChip(
                label: Text(entry.$2),
                selected: selected,
                selectedColor: entry.$1 == 'disputed'
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFECFDF5),
                onSelected: (_) => setState(() => _paymentStatus = entry.$1),
              );
            }).toList(),
          ),
          const SizedBox(height: 6),
          const Text(
            'If you mark a payment as Disputed, it overrides any technician claim and alerts UstadPlace Admin.',
            style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 18),
          const Text(
            'Complete & Rate Technician',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: List.generate(
              5,
              (idx) => IconButton(
                onPressed: () => setState(() => _rating = idx + 1),
                icon: Icon(
                  idx < _rating ? Icons.star_rounded : Icons.star_border_rounded,
                  color: UstadTheme.amber,
                  size: 32,
                ),
              ),
            ),
          ),
          TextField(
            controller: _commentCtrl,
            decoration: const InputDecoration(
              labelText: 'Review Comment',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
              backgroundColor: _paymentStatus == 'disputed'
                  ? UstadTheme.crimson
                  : UstadTheme.emeraldDark,
            ),
            onPressed: _saving
                ? null
                : () async {
                    setState(() => _saving = true);
                    await CustomerSupabaseService.instance
                        .updateCustomerPaymentStatus(
                      jobId: widget.jobId,
                      paymentMethodExpected: _paymentMethod,
                      paymentStatus: _paymentStatus,
                    );
                    if (_paymentStatus == 'disputed') {
                      await CustomerSupabaseService.instance
                          .submitSupportTicket(
                        category: 'payment_dispute',
                        subject: 'Payment dispute on Job ${widget.jobId}',
                        description:
                            'Customer marked payment as disputed ($_paymentMethod). Note: ${_commentCtrl.text.trim()}',
                        jobId: widget.jobId,
                      );
                    }
                    final res = await CustomerSupabaseService.instance
                        .completeAndReview(
                      jobId: widget.jobId,
                      workerId: widget.workerId,
                      rating: _rating,
                      comment: _commentCtrl.text.trim(),
                    );
                    if (!context.mounted) return;
                    setState(() => _saving = false);
                    if (res.ok) {
                      Navigator.of(context).popUntil((r) => r.isFirst);
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                              res.error ?? 'Could not submit completion/review.'),
                        ),
                      );
                    }
                  },
            child: Text(
              _saving
                  ? 'Saving...'
                  : _paymentStatus == 'disputed'
                      ? 'Submit Payment Dispute & Review'
                      : 'Confirm Payment ($_paymentStatus) & Submit Review',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
