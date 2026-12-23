import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProMoneyTab extends StatefulWidget {
  final ProWorkerProfile worker;
  final bool isUrdu;
  final VoidCallback onOpenSupport;
  final VoidCallback onRefresh;

  const ProMoneyTab({
    super.key,
    required this.worker,
    required this.isUrdu,
    required this.onOpenSupport,
    required this.onRefresh,
  });

  @override
  State<ProMoneyTab> createState() => _ProMoneyTabState();
}

class _ProMoneyTabState extends State<ProMoneyTab> {
  List<ProJobItem> _completedJobs = [];
  List<ProPassTransaction> _transactions = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final results = await Future.wait([
      ProSupabaseService.instance.fetchCompletedJobs(),
      ProSupabaseService.instance.fetchPassTransactions(),
    ]);
    if (!mounted) return;
    setState(() {
      _completedJobs = results[0] as List<ProJobItem>;
      _transactions = results[1] as List<ProPassTransaction>;
      _loading = false;
    });
  }

  int get _totalEarnings => _completedJobs.fold<int>(
        0,
        (sum, j) => sum + (j.offerPricePkr ?? 0),
      );

  List<int> _dailyTotals() {
    // Index 0 = Mon ... 6 = Sun
    final totals = List<int>.filled(7, 0);
    final now = DateTime.now();
    for (final j in _completedJobs) {
      final dt = j.completedAt ?? j.createdAt;
      if (now.difference(dt).inDays <= 7) {
        totals[(dt.weekday - 1).clamp(0, 6)] += (j.offerPricePkr ?? 0);
      }
    }
    return totals;
  }

  @override
  Widget build(BuildContext context) {
    final daysLeft = widget.worker.passDaysLeft;
    final daily = _dailyTotals();
    final maxDaily = daily.reduce((a, b) => a > b ? a : b);
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Earnings',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: widget.onOpenSupport,
                    icon: const Icon(Icons.support_agent_rounded, size: 18),
                    label: const Text('Support'),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Free pilot banner (respects ProConfig.enablePaidPasses)
              if (!ProConfig.enablePaidPasses)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: ProTheme.cardDecoration(
                    color: ProTheme.onlineSoftBg,
                    borderColor: ProTheme.emerald.withValues(alpha: 0.45),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_rounded,
                          color: ProTheme.emeraldDark, size: 22),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Free pilot · 0% commission',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: ProTheme.emeraldDark,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'You keep 100% of the cash customers pay you.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF065F46),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          daysLeft > 0
                              ? 'Pro Pass: $daysLeft days left'
                              : 'Pro Pass Expired',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: ProTheme.brandInk,
                        ),
                        onPressed: () async {
                          await Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProWalletScreen(daysLeft: daysLeft),
                            ),
                          );
                          await _load();
                          widget.onRefresh();
                        },
                        child: const Text('Manage'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 14),

              // Two KPI Cards: Cash collected | Jobs done
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PKR $_totalEarnings',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Theme.of(context).colorScheme.onSurface,
                              fontFeatures: ProTheme.tabular,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Cash collected',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_completedJobs.length}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: ProTheme.brandTeal,
                              fontFeatures: ProTheme.tabular,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Jobs done',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Daily cash 7-day bar chart (Teal bars)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Daily cash',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 120,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(7, (i) {
                          final value = daily[i];
                          final frac =
                              maxDaily > 0 ? (value / maxDaily) : 0.08;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: FractionallySizedBox(
                                      heightFactor:
                                          frac.clamp(0.08, 1.0).toDouble(),
                                      child: Container(
                                        width: 22,
                                        decoration: BoxDecoration(
                                          color: value > 0
                                              ? ProTheme.brandTeal
                                              : ProTheme.borderHairline,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  dayLabels[i],
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: ProTheme.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              const Text(
                'Completed jobs',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_completedJobs.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                  child: const Text(
                    'No completed jobs yet. Complete your first repair to see earnings here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: ProTheme.inkMuted),
                  ),
                )
              else
                ..._completedJobs.map(
                  (job) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
                    child: ListTile(
                      title: Text(
                        job.titleEn,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        job.customerName,
                        style: const TextStyle(
                            fontSize: 12, color: ProTheme.inkMuted),
                      ),
                      trailing: Text(
                        'PKR ${job.offerPricePkr ?? 0} ✓',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: ProTheme.emeraldDark,
                          fontFeatures: ProTheme.tabular,
                        ),
                      ),
                    ),
                  ),
                ),
              if (ProConfig.enablePaidPasses && _transactions.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Pass transactions',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class ProWalletScreen extends StatefulWidget {
  final int daysLeft;
  const ProWalletScreen({super.key, required this.daysLeft});

  @override
  State<ProWalletScreen> createState() => _ProWalletScreenState();
}

class _ProWalletScreenState extends State<ProWalletScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _tidCtrl = TextEditingController();
  int _planDays = 7;
  String _provider = 'NayaPay';
  bool _saving = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _tidCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final amountPkr = _planDays == 30 ? 1499 : 499;
    return Scaffold(
      appBar: AppBar(title: const Text('Zero-Commission Pass Wallet')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('7 Days · PKR 499'),
                selected: _planDays == 7,
                onSelected: (_) => setState(() => _planDays = 7),
              ),
              ChoiceChip(
                label: const Text('30 Days · PKR 1,499'),
                selected: _planDays == 30,
                onSelected: (_) => setState(() => _planDays = 30),
              ),
            ],
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () {
              Clipboard.setData(
                  const ClipboardData(text: ProConfig.nayapayNumber));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Payment number copied.')),
              );
            },
            icon: const Icon(Icons.copy_rounded, size: 16),
            label: const Text('Copy NayaPay: ${ProConfig.nayapayNumber}'),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _provider,
            decoration: const InputDecoration(labelText: 'Payment Method'),
            items: const ['NayaPay', 'JazzCash', 'EasyPaisa']
                .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _provider = v);
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Sender Wallet Phone'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _tidCtrl,
            decoration: const InputDecoration(labelText: 'Transaction ID (TID)'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: ProTheme.brandTeal),
            onPressed: _saving
                ? null
                : () async {
                    setState(() => _saving = true);
                    final res =
                        await ProSupabaseService.instance.submitPassPayment(
                      planDays: _planDays,
                      amountPkr: amountPkr,
                      provider: _provider,
                      walletPhone: _phoneCtrl.text.trim(),
                      referenceCode: _tidCtrl.text.trim(),
                    );
                    if (!context.mounted) return;
                    setState(() => _saving = false);
                    if (res.ok) {
                      Navigator.of(context).pop();
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(res.error ?? 'Failed.')),
                      );
                    }
                  },
            child: Text(_saving ? 'Submitting...' : 'Submit for Approval'),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => launchUrl(
              Uri.parse('https://wa.me/${ProConfig.supportWhatsAppNumber}'),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('Need help? WhatsApp Support'),
          ),
        ],
      ),
    );
  }
}
