import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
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
      appBar: AppBar(title: const Text('Active Repair & Family Safety')),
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
                Text(
                  'Agreed Cash Total: ${formatPkr(widget.agreedPkr)} (Pay direct cash after repair)',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 12),
                StreamBuilder<JobRequest?>(
                  stream: CustomerSupabaseService.instance.watchJob(widget.jobId),
                  builder: (context, snap) {
                    final job = snap.data;
                    final pct = job?.workerProgressPct ?? 25;
                    final statusText = (job?.status ?? 'arriving').toUpperCase();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Technician Status: $statusText',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: const TextStyle(
                                color: UstadTheme.emerald,
                                fontWeight: FontWeight.w800,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (pct / 100).clamp(0.1, 1.0),
                            minHeight: 6,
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
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () {
              Share.share(
                'UstadPlace Family Safety Card: A CNIC-verified technician (${_workerContact?.fullName ?? 'Verified Ustad'}) is arriving for our repair (${formatPkr(widget.agreedPkr)} agreed). Job Ref: ${widget.jobId}',
              );
            },
            icon: const Icon(Icons.shield_rounded, color: UstadTheme.emeraldDark),
            label: const Text('Share WhatsApp Family Safety Card'),
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 24),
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
              backgroundColor: UstadTheme.emeraldDark,
            ),
            onPressed: _saving
                ? null
                : () async {
                    setState(() => _saving = true);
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
              _saving ? 'Saving...' : 'Confirm Cash Paid & Submit Review',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
