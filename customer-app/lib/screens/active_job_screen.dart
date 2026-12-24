import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/marketplace_models.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';
import 'final_receipt_screen.dart';
import 'job_chat_screen.dart';
import 'price_agreement_screen.dart';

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

  Future<void> _openChat() async {
    final name = _workerContact?.fullName ?? 'Verified Ustad';
    final thread = await CustomerSupabaseService.instance.getOrCreateChatThread(
      jobId: widget.jobId,
      technicianId: widget.workerId,
      technicianName: name,
    );
    if (!mounted || thread == null) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => JobChatScreen(
          thread: thread,
          peerName: name,
          jobTitle: 'Active repair',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final techName = _workerContact?.fullName ?? 'Verified Ustad';

    return Scaffold(
      backgroundColor: UstadTheme.surfaceBg,
      appBar: AppBar(title: const Text('Live tracking')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: StreamBuilder<JobRequest?>(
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
              const timeline = [
                ('Quote accepted', 'Booking confirmed with fixed price'),
                ('On the way', 'Technician is heading to your address'),
                ('Arrived', 'Technician reached your location'),
                ('Work in progress', 'Repair underway at your home'),
                ('Pay and review', 'Pay directly & rate your experience'),
              ];

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                children: [
                  // Top ETA & Confirmed Quote Banner
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: UstadTheme.brandInk,
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(
                                    UstadTheme.pillRadius),
                              ),
                              child: const Text(
                                '12 min · 0.7 km',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: UstadTheme.tabular,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color:
                                    UstadTheme.emerald.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(
                                    UstadTheme.pillRadius),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: const TextStyle(
                                  color: UstadTheme.emerald,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (AppConfig.enableStartPin) ...[
                          const Text(
                            '4-DIGIT ARRIVAL START PIN',
                            style: TextStyle(
                              color: UstadTheme.emerald,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.startPin,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              letterSpacing: 8,
                              fontWeight: FontWeight.w900,
                              fontFeatures: UstadTheme.tabular,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ] else ...[
                          const Text(
                            'CONFIRMED QUOTATION TOTAL',
                            style: TextStyle(
                              color: Color(0xFF5EEAD4),
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                              letterSpacing: 0.6,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'PKR ${widget.agreedPkr}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              fontFeatures: UstadTheme.tabular,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        const Text(
                          'Pay directly to technician after work (Cash, JazzCash, Easypaisa, or agreed method). UstadPlace does not hold funds.',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Technician Status Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: UstadTheme.cardDecoration(),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: UstadTheme.brandTeal,
                          child: Text(
                            _initials(techName),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$techName is on the way',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                _workerContact?.phone.isNotEmpty == true
                                    ? _workerContact!.phone
                                    : 'Verified technician · ★ 4.9',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: UstadTheme.slateMuted,
                                  fontFeatures: UstadTheme.tabular,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          onPressed: _openChat,
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 18),
                        ),
                        const SizedBox(width: 6),
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: UstadTheme.brandTeal,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _workerContact?.phone.isNotEmpty == true
                              ? () => launchUrl(
                                    Uri.parse('tel:${_workerContact!.phone}'),
                                  )
                              : null,
                          icon: const Icon(Icons.call_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // PRD v1.1 Quick Actions: Price Agreement (C08) & Final Receipt (C10/C11)
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            side: const BorderSide(color: UstadTheme.brandTeal),
                            foregroundColor: UstadTheme.brandTeal,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => PriceAgreementScreen(
                                jobId: widget.jobId,
                                technicianName: techName,
                                tradeLabel: job?.trade.labelEn ?? 'Technician',
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.handshake_outlined, size: 18),
                          label: const Text(
                            'Price agreement',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            backgroundColor: UstadTheme.brandTeal,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => FinalReceiptScreen(
                                jobId: widget.jobId,
                                technicianName: techName,
                              ),
                            ),
                          ),
                          icon:
                              const Icon(Icons.receipt_long_outlined, size: 18),
                          label: const Text(
                            'Final receipt',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Vertical 5-Step Progress Timeline
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: UstadTheme.cardDecoration(elevated: false),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Job progress',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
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
                                          ? UstadTheme.brandTeal
                                          : UstadTheme.surfaceBg,
                                      border: Border.all(
                                        color: reached
                                            ? UstadTheme.brandTeal
                                            : UstadTheme.borderHairline,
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
                                      height: 28,
                                      color: i < activeStep
                                          ? UstadTheme.brandTeal
                                          : UstadTheme.borderHairline,
                                    ),
                                ],
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        timeline[i].$1,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: reached
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: reached
                                              ? UstadTheme.brandInk
                                              : UstadTheme.slateMuted,
                                        ),
                                      ),
                                      Text(
                                        timeline[i].$2,
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          color: UstadTheme.slateMuted,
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
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: isPending
                                  ? UstadTheme.amberSoftBg
                                  : UstadTheme.surfaceCard,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isPending
                                    ? UstadTheme.amber
                                    : UstadTheme.borderHairline,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      isPending
                                          ? 'EXTRA WORK APPROVAL NEEDED'
                                          : 'EXTRA WORK · ${req.status.toUpperCase()}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                        color: isPending
                                            ? UstadTheme.amberInk
                                            : UstadTheme.slateMuted,
                                      ),
                                    ),
                                    Text(
                                      '+PKR ${req.additionalPkr}',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w900,
                                        fontFeatures: UstadTheme.tabular,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(req.description,
                                    style: const TextStyle(fontSize: 13)),
                                if (isPending) ...[
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton(
                                          onPressed: () async {
                                            await CustomerSupabaseService
                                                .instance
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
                                            backgroundColor:
                                                UstadTheme.emeraldDark,
                                          ),
                                          onPressed: () async {
                                            await CustomerSupabaseService
                                                .instance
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

                  // Direct Payment Method & Status Card (D-003, CUS-12)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: UstadTheme.cardDecoration(elevated: false),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Direct Payment Method & Status',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: const [
                            ('cash', 'Cash'),
                            ('jazzcash', 'JazzCash'),
                            ('easypaisa', 'Easypaisa'),
                            ('other', 'Other'),
                          ].map((entry) {
                            return ChoiceChip(
                              label: Text(entry.$2),
                              selected: _paymentMethod == entry.$1,
                              onSelected: (_) =>
                                  setState(() => _paymentMethod = entry.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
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
                                  ? UstadTheme.crimsonSoftBg
                                  : UstadTheme.onlineSoftBg,
                              onSelected: (_) =>
                                  setState(() => _paymentStatus = entry.$1),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'If you mark a payment as Disputed, it overrides any technician claim and alerts UstadPlace Admin.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: UstadTheme.slateMuted,
                          ),
                        ),
                        const Divider(height: 22),
                        const Text(
                          'Complete & Rate Technician',
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: List.generate(
                            5,
                            (idx) => IconButton(
                              onPressed: () =>
                                  setState(() => _rating = idx + 1),
                              icon: Icon(
                                idx < _rating
                                    ? Icons.star_rounded
                                    : Icons.star_border_rounded,
                                color: UstadTheme.amber,
                                size: 30,
                              ),
                            ),
                          ),
                        ),
                        TextField(
                          controller: _commentCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Review Comment',
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: _paymentStatus == 'disputed'
                                  ? UstadTheme.crimson
                                  : UstadTheme.brandTeal,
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
                                        subject:
                                            'Payment dispute on Job ${widget.jobId}',
                                        description:
                                            'Customer marked payment as disputed ($_paymentMethod). Note: ${_commentCtrl.text.trim()}',
                                        jobId: widget.jobId,
                                      );
                                    }
                                    final res = await CustomerSupabaseService
                                        .instance
                                        .completeAndReview(
                                      jobId: widget.jobId,
                                      workerId: widget.workerId,
                                      rating: _rating,
                                      comment: _commentCtrl.text.trim(),
                                    );
                                    if (!context.mounted) return;
                                    setState(() => _saving = false);
                                    if (res.ok) {
                                      Navigator.of(context)
                                          .popUntil((r) => r.isFirst);
                                    } else {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            res.error ??
                                                'Could not submit completion/review.',
                                          ),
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
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (AppConfig.enableFamilySafetyCard) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48)),
                      onPressed: () {
                        Share.share(
                          'UstadPlace Family Safety Card: A verified technician ($techName) is arriving for our repair (${formatPkr(widget.agreedPkr)} agreed). Job Ref: ${widget.jobId}',
                        );
                      },
                      icon: const Icon(Icons.shield_rounded,
                          color: UstadTheme.emeraldDark),
                      label: const Text('Share WhatsApp Family Safety Card'),
                    ),
                    const SizedBox(height: 10),
                  ],

                  // Bottom Safety & Report a problem buttons
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: UstadTheme.amberSoftBg,
                            foregroundColor: UstadTheme.amberInk,
                            elevation: 0,
                          ),
                          onPressed: () async {
                            final res = await CustomerSupabaseService.instance
                                .submitSupportTicket(
                              category: 'sos',
                              subject:
                                  'Safety / Help requested on Job ${widget.jobId}',
                              description:
                                  'Customer tapped Safety from ActiveJobScreen.',
                              jobId: widget.jobId,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  res.ok
                                      ? 'Safety alert sent to UstadPlace Ops.'
                                      : (res.error ??
                                          'Could not send safety alert.'),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.shield_outlined, size: 18),
                          label: const Text('Safety'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final res = await CustomerSupabaseService.instance
                                .submitSupportTicket(
                              category: 'complaint',
                              subject:
                                  'Problem reported on Job ${widget.jobId}',
                              description:
                                  'Customer tapped Report a problem from ActiveJobScreen.',
                              jobId: widget.jobId,
                            );
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  res.ok
                                      ? 'Report sent to UstadPlace Support.'
                                      : (res.error ??
                                          'Could not submit report.'),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.flag_outlined, size: 18),
                          label: const Text('Report a problem'),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
