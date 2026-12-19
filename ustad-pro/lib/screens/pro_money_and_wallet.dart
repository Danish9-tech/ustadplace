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

  int get _todayEarnings {
    final now = DateTime.now();
    return _completedJobs
        .where((j) {
          final dt = j.completedAt ?? j.createdAt;
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        })
        .fold<int>(0, (sum, j) => sum + (j.offerPricePkr ?? 0));
  }

  int get _totalEarnings => _completedJobs.fold<int>(
        0,
        (sum, j) => sum + (j.offerPricePkr ?? 0),
      );

  @override
  Widget build(BuildContext context) {
    final isUrdu = widget.isUrdu;
    final daysLeft = widget.worker.passDaysLeft;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isUrdu ? 'آمدنی اور والٹ' : 'Money',
                style: const TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.6,
                ),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: ProTheme.emeraldDark,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: widget.onOpenSupport,
                icon: const Icon(Icons.support_agent_rounded, size: 18),
                label: Text(isUrdu ? 'مدد' : 'Support'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Today Hero Earnings + 7-Day Mini Tracker (Yango Pro style)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rs. $_todayEarnings',
                            style: const TextStyle(
                              fontSize: 36,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1,
                            ),
                          ),
                          Text(
                            isUrdu
                                ? 'آج کی نقد کمائی (0% کٹوتی)'
                                : 'Today · 100% Cash Kept',
                            style: const TextStyle(
                              color: ProTheme.inkMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      _WeeklyBars(completedJobs: _completedJobs),
                    ],
                  ),
                  const Divider(height: 24),
                  Row(
                    children: [
                      const Icon(Icons.history_rounded, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          '${_completedJobs.length} completed jobs · Rs. $_totalEarnings total cash',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Pilot Mode Banner / Paid Pass Card (D-005 feature flag)
          if (!ProConfig.enablePaidPasses)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: ProTheme.cardDecoration(
                color: ProTheme.onlineSoftBg,
                borderColor: ProTheme.emerald.withValues(alpha: 0.45),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: ProTheme.emerald.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.verified_rounded,
                          color: ProTheme.emeraldDark,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Free Pilot Mode — 0% Commission',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: ProTheme.emeraldDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'No pass is required during the pilot. Receive jobs, chat with customers, and keep 100% of your direct earnings (Cash / JazzCash / Easypaisa).',
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.4,
                      color: Color(0xFF065F46),
                    ),
                  ),
                ],
              ),
            )
          else
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isUrdu ? 'پرو پاس بیلنس' : 'Pro Pass Status',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: ProTheme.inkMuted,
                          ),
                        ),
                        Text(
                          daysLeft > 0 ? '$daysLeft Days Left' : 'Expired',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: daysLeft > 0
                                ? ProTheme.emeraldDark
                                : ProTheme.crimson,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '0% Commission Partner · All customer cash goes directly to you.',
                      style: TextStyle(fontSize: 12, color: ProTheme.inkMuted),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: ProTheme.obsidian,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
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
                        icon: const Icon(Icons.add_card_rounded, size: 18),
                        label: Text(
                          daysLeft > 0
                              ? 'Extend Zero-Commission Pass'
                              : 'Activate Pro Pass (Rs. 499 / 7d)',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),

          Text(
            isUrdu ? 'حالیہ مکمل کام' : 'Recent Completed Cash Jobs',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else if (_completedJobs.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Complete your first repair job to see cash earnings here.',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            ..._completedJobs.map(
              (job) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: ProTheme.emerald.withValues(alpha: 0.14),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: ProTheme.emeraldDark,
                    ),
                  ),
                  title: Text(
                    isUrdu ? job.titleUr : job.titleEn,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${job.customerName} · ${zoneLabel(job.neighborhoodId, isUrdu)}',
                  ),
                  trailing: Text(
                    '+Rs. ${job.offerPricePkr ?? 0}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      color: ProTheme.emeraldDark,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),

          if (_transactions.isNotEmpty) ...[
            const SizedBox(height: 14),
            Text(
              isUrdu ? 'پاس ٹرانزیکشنز' : 'Pass Top-Up History',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            ..._transactions.map(
              (tx) => Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  leading: const Icon(
                    Icons.receipt_long_rounded,
                    color: ProTheme.amber,
                  ),
                  title: Text(
                    '${tx.planDays}-Day Pass · ${tx.provider}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text('TID: ${tx.referenceCode}'),
                  trailing: Chip(
                    label: Text(
                      tx.status.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WeeklyBars extends StatelessWidget {
  final List<ProJobItem> completedJobs;
  const _WeeklyBars({required this.completedJobs});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(7, (idx) {
        final day = now.subtract(Duration(days: 6 - idx));
        final count = completedJobs.where((j) {
          final d = j.completedAt ?? j.createdAt;
          return d.year == day.year && d.month == day.month && d.day == day.day;
        }).length;
        final isToday = idx == 6;
        final barHeight = (6 + count * 10).clamp(6, 36).toDouble();
        return Padding(
          padding: const EdgeInsets.only(left: 6),
          child: Column(
            children: [
              Container(
                width: 14,
                height: barHeight,
                decoration: BoxDecoration(
                  color: isToday
                      ? ProTheme.actionBlue
                      : (count > 0 ? ProTheme.emerald : ProTheme.mutedSurface),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                  color: isToday ? ProTheme.actionBlue : ProTheme.inkMuted,
                ),
              ),
            ],
          ),
        );
      }),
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
  int _selectedDays = 30;
  String _provider = 'NayaPay';
  bool _saving = false;

  int get _planAmount => _selectedDays == 7 ? 499 : 1499;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _tidCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Zero-Commission Pass Wallet')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: ProTheme.obsidian,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '0% COMMISSION CUT',
                  style: TextStyle(
                    color: ProTheme.emerald,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${widget.daysLeft} Days Left',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Wallet Number: ${ProConfig.nayapayNumber}',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(
                          const ClipboardData(text: ProConfig.nayapayNumber),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Copied 03362377416!'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Select Pro Pass Plan',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('7 Days · Rs. 499'),
                  selected: _selectedDays == 7,
                  onSelected: (_) => setState(() => _selectedDays = 7),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ChoiceChip(
                  label: const Text('30 Days · Rs. 1,499'),
                  selected: _selectedDays == 30,
                  onSelected: (_) => setState(() => _selectedDays = 30),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _provider,
            decoration: const InputDecoration(
              labelText: 'Payment Wallet',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(value: 'NayaPay', child: Text('NayaPay')),
              DropdownMenuItem(value: 'JazzCash', child: Text('JazzCash')),
              DropdownMenuItem(value: 'EasyPaisa', child: Text('EasyPaisa')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _provider = v);
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Sender Wallet Mobile Number',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _tidCtrl,
            decoration: const InputDecoration(
              labelText: 'Transaction ID (TID)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              backgroundColor: ProTheme.emeraldDark,
            ),
            onPressed: _saving
                ? null
                : () async {
                    if (_tidCtrl.text.trim().isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Enter Transaction ID (TID).')),
                      );
                      return;
                    }
                    setState(() => _saving = true);
                    final res = await ProSupabaseService.instance.submitPassPayment(
                      planDays: _selectedDays,
                      amountPkr: _planAmount,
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
                        SnackBar(content: Text(res.error ?? 'Failed to submit TID.')),
                      );
                    }
                  },
            child: Text(
              _saving
                  ? 'Submitting...'
                  : 'Submit Rs. $_planAmount Receipt (+$_selectedDays Days)',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () {
              final uri = Uri.parse(
                'https://wa.me/${ProConfig.supportWhatsAppNumber}?text=UstadPlace%20Pro%20Pass%20Receipt%20($_selectedDays%20days)',
              );
              launchUrl(uri, mode: LaunchMode.externalApplication);
            },
            icon: const Icon(Icons.chat_rounded, color: ProTheme.emeraldDark),
            label: const Text('Send Screenshot on WhatsApp Support'),
          ),
        ],
      ),
    );
  }
}
