import 'package:flutter/material.dart';
import '../services/pro_prd_service.dart';
import '../theme/pro_theme.dart';
import '../widgets/easy_pro_ui.dart';

/// PRD v1.1 — T09: Agreed-Price Message Sheet (Urdu/English, Easy Ustad Pro).
/// Sent only after physical inspection (or as a revision during work_in_progress).
class AgreedPriceSheet extends StatefulWidget {
  final String jobId;
  final bool isRevision;
  final int initialLabor;
  final int initialMaterials;

  const AgreedPriceSheet({
    super.key,
    required this.jobId,
    this.isRevision = false,
    this.initialLabor = 800,
    this.initialMaterials = 0,
  });

  static Future<bool> show(
    BuildContext context, {
    required String jobId,
    bool isRevision = false,
  }) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => AgreedPriceSheet(jobId: jobId, isRevision: isRevision),
    );
    return result == true;
  }

  @override
  State<AgreedPriceSheet> createState() => _AgreedPriceSheetState();
}

class _AgreedPriceSheetState extends State<AgreedPriceSheet> {
  late int _labor;
  late int _materials;
  final _scopeCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _labor = widget.initialLabor;
    _materials = widget.initialMaterials;
  }

  @override
  void dispose() {
    _scopeCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  int get _total => _labor + _materials;

  Future<void> _send() async {
    if (_scopeCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write short work scope / کام کی تفصیل لکھیں'),
        ),
      );
      return;
    }
    setState(() => _sending = true);
    final res = await ProPrdService.instance.sendPriceAgreement(
      jobId: widget.jobId,
      laborPkr: _labor,
      materialsPkr: _materials,
      otherPkr: 0,
      scope: _scopeCtrl.text,
      explanation: _noteCtrl.text,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!res.ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res.error ?? 'Could not send agreement.')),
      );
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF3F3F46) : const Color(0xFFCBD5E1),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              widget.isRevision
                  ? 'Extra work / اضافی کام کی قیمت'
                  : 'Agreed price / طے شدہ قیمت',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Customer must tap Agree before paid work begins.',
              style: theme.textTheme.bodySmall?.copyWith(
                color: isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted,
              ),
            ),
            const SizedBox(height: 16),
            _stepperRow(
              label: 'Labour / مزدوری',
              value: _labor,
              onChanged: (v) => setState(() => _labor = v.clamp(0, 50000)),
            ),
            const SizedBox(height: 10),
            _stepperRow(
              label: 'Parts / سامان',
              value: _materials,
              onChanged: (v) => setState(() => _materials = v.clamp(0, 50000)),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: ProTheme.brandTeal.withValues(alpha: isDark ? 0.18 : 0.10),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total / کل رقم',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'PKR $_total',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontFeatures: ProTheme.tabular,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _scopeCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Work scope / کام کی تفصیل',
                hintText: 'e.g. Fan capacitor replacement & check',
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note (optional) / اضافی بات',
                hintText: 'Discussed after inspection',
                errorMaxLines: 2,
              ),
            ),
            const SizedBox(height: 16),
            TactileScaleButton(
              onTap: _sending ? null : _send,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _sending ? null : _send,
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(54),
                  ),
                  icon: const Icon(Icons.send_rounded),
                  label: const Text(
                    'Send for Approval · منظوری کے لیے بھیجیں',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepperRow({
    required String label,
    required int value,
    required ValueChanged<int> onChanged,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.outlined(
          onPressed: () => onChanged(value - 100),
          icon: const Icon(Icons.remove),
        ),
        SizedBox(
          width: 92,
          child: Text(
            'PKR $value',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontFeatures: ProTheme.tabular,
            ),
          ),
        ),
        IconButton.outlined(
          onPressed: () => onChanged(value + 100),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
