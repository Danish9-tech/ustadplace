import 'package:flutter/material.dart';
import '../services/pro_supabase_service.dart';

class ProWalletScreen extends StatefulWidget {
  final int daysLeft;
  const ProWalletScreen({super.key, required this.daysLeft});

  @override
  State<ProWalletScreen> createState() => _ProWalletScreenState();
}

class _ProWalletScreenState extends State<ProWalletScreen> {
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _tidCtrl = TextEditingController();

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
              color: const Color(0xFF09090B),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '0% COMMISSION CUT',
                  style: TextStyle(
                    color: Color(0xFF10B981),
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
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Send Rs. 1,499 (30-Day Pro Pass) via NayaPay to 03362377416 and submit TID below.',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Your NayaPay Mobile Number',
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
              backgroundColor: const Color(0xFF059669),
            ),
            onPressed: () async {
              await ProSupabaseService.instance.submitPassPayment(
                planDays: 30,
                amountPkr: 1499,
                walletPhone: _phoneCtrl.text.trim(),
                referenceCode: _tidCtrl.text.trim(),
              );
              if (!context.mounted) return;
              Navigator.of(context).pop();
            },
            child: const Text('Submit Pass Receipt (+30 Days)'),
          ),
        ],
      ),
    );
  }
}
