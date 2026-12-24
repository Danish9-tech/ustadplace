import 'package:flutter/material.dart';
import '../services/pro_prd_service.dart';
import '../theme/pro_theme.dart';
import '../widgets/easy_pro_ui.dart';

/// PRD v1.1 — T11 & T12: Final Bill Submission -> Atomic Digital Receipt Generation.
class FinalBillScreen extends StatefulWidget {
  final String jobId;
  final int acceptedTotalPkr;
  final String acceptedScope;

  const FinalBillScreen({
    super.key,
    required this.jobId,
    required this.acceptedTotalPkr,
    required this.acceptedScope,
  });

  @override
  State<FinalBillScreen> createState() => _FinalBillScreenState();
}

class _FinalBillScreenState extends State<FinalBillScreen> {
  final _laborCtrl = TextEditingController();
  final _partsCtrl = TextEditingController(text: '0');
  final _workDoneCtrl = TextEditingController();
  bool _cashReceived = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _laborCtrl.text = widget.acceptedTotalPkr.toString();
    _workDoneCtrl.text = widget.acceptedScope;
  }

  @override
  void dispose() {
    _laborCtrl.dispose();
    _partsCtrl.dispose();
    _workDoneCtrl.dispose();
    super.dispose();
  }

  int get _labor => int.tryParse(_laborCtrl.text.trim()) ?? 0;
  int get _parts => int.tryParse(_partsCtrl.text.trim()) ?? 0;
  int get _total => _labor + _parts;

  Future<void> _submit() async {
    if (_total <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Total must be greater than PKR 0.')),
      );
      return;
    }
    if (_total > widget.acceptedTotalPkr) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bill (PKR $_total) exceeds accepted agreement (PKR ${widget.acceptedTotalPkr}). Send extra work agreement first.',
          ),
        ),
      );
      return;
    }
    setState(() => _submitting = true);
    final res = await ProPrdService.instance.submitFinalBillAndReceipt(
      jobId: widget.jobId,
      workItems: [
        {'description': _workDoneCtrl.text.trim(), 'quantity': 1},
      ],
      charges: [
        if (_labor > 0)
          {'charge_type': 'labor', 'label': 'Labour charges', 'amount_pkr': _labor},
        if (_parts > 0)
          {'charge_type': 'material', 'label': 'Materials / parts', 'amount_pkr': _parts},
      ],
      workPerformed: _workDoneCtrl.text,
      cashReportedPaid: _cashReceived,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not submit final bill.')),
      );
      return;
    }
    final receiptNo = res.data?['receipt_number'] ?? '';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Receipt $receiptNo generated and sent to customer.'),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final overCap = _total > widget.acceptedTotalPkr;

    return Scaffold(
      appBar: AppBar(title: const Text('Final bill · حتمی بل')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF18181B) : Colors.white,
                borderRadius: BorderRadius.circular(ProTheme.cardRadius),
                border: Border.all(
                  color: overCap ? ProTheme.crimson : ProTheme.brandTeal,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Approved cap: PKR ${widget.acceptedTotalPkr}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: ProTheme.tabular,
                      color: overCap ? ProTheme.crimson : ProTheme.brandTeal,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Submitting this bill automatically creates a permanent digital cash receipt for the customer.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _workDoneCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Work performed / مکمل کیا گیا کام',
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _laborCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Labour charges (PKR) / مزدوری',
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _partsCtrl,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Materials / parts (PKR) / سامان',
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _cashReceived,
              onChanged: (v) => setState(() => _cashReceived = v),
              title: const Text('Cash received / نقد رقم مل گئی'),
              subtitle: const Text('Customer confirms payment separately.'),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Final Total / کل بل',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'PKR $_total',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    fontFeatures: ProTheme.tabular,
                    color: overCap ? ProTheme.crimson : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TactileScaleButton(
              onTap: (_submitting || overCap) ? null : _submit,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: (_submitting || overCap) ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                  ),
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Submit Bill & Generate Receipt · بل جمع کریں'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
