import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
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
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: () {
              Share.share(
                'UstadPlace Family Safety Card: A CNIC-verified technician is arriving for our repair (${formatPkr(widget.agreedPkr)} agreed). Job Ref: ${widget.jobId}',
              );
            },
            icon: const Icon(Icons.shield_rounded, color: UstadTheme.emeraldDark),
            label: const Text('Share WhatsApp Family Safety Card'),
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
                    await CustomerSupabaseService.instance.completeAndReview(
                      jobId: widget.jobId,
                      workerId: widget.workerId,
                      rating: _rating,
                      comment: _commentCtrl.text.trim(),
                    );
                    if (!context.mounted) return;
                    Navigator.of(context).popUntil((r) => r.isFirst);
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
