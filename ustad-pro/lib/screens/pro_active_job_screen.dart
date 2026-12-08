import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/pro_supabase_service.dart';

class ProActiveJobScreen extends StatefulWidget {
  final String? jobId;
  final String? customerPhone;
  final double? destLat;
  final double? destLng;

  const ProActiveJobScreen({
    super.key,
    this.jobId,
    this.customerPhone,
    this.destLat,
    this.destLng,
  });

  @override
  State<ProActiveJobScreen> createState() => _ProActiveJobScreenState();
}

class _ProActiveJobScreenState extends State<ProActiveJobScreen> {
  final TextEditingController _pinCtrl = TextEditingController();
  bool _verifying = false;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.jobId == null) {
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        Card(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Enter Customer 4-Digit Arrival PIN',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                ),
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
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: _verifying
                      ? null
                      : () async {
                          setState(() => _verifying = true);
                          await ProSupabaseService.instance.verifyStartPin(
                            jobId: widget.jobId!,
                            pin: _pinCtrl.text,
                          );
                          if (mounted) setState(() => _verifying = false);
                        },
                  child: Text(_verifying ? 'Verifying...' : 'Verify Arrival PIN'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (widget.destLat != null && widget.destLng != null)
          OutlinedButton.icon(
            onPressed: () {
              final uri = Uri.parse(
                'https://www.google.com/maps/dir/?api=1&destination=${widget.destLat},${widget.destLng}',
              );
              launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.navigation_rounded),
            label: const Text('Open Google Maps Turn-by-Turn'),
          ),
        const SizedBox(height: 12),
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            backgroundColor: const Color(0xFF059669),
          ),
          onPressed: () async {
            await ProSupabaseService.instance.completeJob(widget.jobId!);
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Job Completed — 100% Cash Collected!')),
            );
          },
          child: const Text(
            'Job Completed — Collect 100% Cash',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
      ],
    );
  }
}
