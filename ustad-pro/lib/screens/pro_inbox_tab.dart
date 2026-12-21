import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProInboxTab extends StatelessWidget {
  final ProWorkerProfile worker;
  final List<ProDiagnosticIssue> issues;
  final bool isUrdu;
  final VoidCallback onToggleLanguage;
  final VoidCallback onOpenKyc;
  final VoidCallback onOpenWallet;

  const ProInboxTab({
    super.key,
    required this.worker,
    required this.issues,
    required this.isUrdu,
    required this.onToggleLanguage,
    required this.onOpenKyc,
    required this.onOpenWallet,
  });

  void _openStoryDialog(
    BuildContext context, {
    required String title,
    required String body,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(body, style: const TextStyle(height: 1.45)),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  void _openSupportSheet(BuildContext context) {
    final subjectCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String category = 'payment';

    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'UstadPlace Pro Support',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.w900),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: category,
                decoration: const InputDecoration(
                  labelText: 'Topic',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'payment', child: Text('Pass / Payment')),
                  DropdownMenuItem(value: 'dispute', child: Text('Job / Customer Issue')),
                  DropdownMenuItem(value: 'kyc', child: Text('CNIC Verification')),
                  DropdownMenuItem(value: 'safety', child: Text('Emergency / Safety')),
                ],
                onChanged: (v) {
                  if (v != null) setSheetState(() => category = v);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: subjectCtrl,
                decoration: const InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Describe issue',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: ProTheme.emeraldDark,
                  minimumSize: const Size.fromHeight(50),
                ),
                onPressed: () async {
                  if (subjectCtrl.text.trim().isEmpty) return;
                  await ProSupabaseService.instance.submitSupportTicket(
                    category: category,
                    subject: subjectCtrl.text,
                    description: descCtrl.text,
                  );
                  if (ctx.mounted) Navigator.of(ctx).pop();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Support ticket submitted — team notified.'),
                    ),
                  );
                },
                child: const Text('Submit Ticket'),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () {
                  launchUrl(
                    Uri.parse('https://wa.me/${ProConfig.supportWhatsAppNumber}'),
                    mode: LaunchMode.externalApplication,
                  );
                },
                icon: const Icon(Icons.chat_rounded, color: ProTheme.emeraldDark),
                label: const Text('Chat on WhatsApp Support'),
              ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
      children: [
        Text(
          isUrdu ? 'پیغامات اور الرٹس' : 'Messages',
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 14),

        // 3 Yango-Pro-style Horizontal Featured Cards with "New" badges
        SizedBox(
          height: 148,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _StoryCard(
                title: isUrdu ? 'حفاظتی خصوصیات' : 'Safety & 4-PIN',
                badge: 'New',
                gradient: const [Color(0xFFFEF3C7), Color(0xFFD1FAE5)],
                icon: Icons.verified_user_rounded,
                iconColor: ProTheme.emeraldDark,
                onTap: () => _openStoryDialog(
                  context,
                  title: '4-PIN Arrival & Family Safety',
                  body:
                      'Always ask the homeowner for their 4-digit Start PIN upon arrival before starting repair work. Both your location and arrival timestamp stay verified in the Safety Log.',
                ),
              ),
              const SizedBox(width: 10),
              _StoryCard(
                title: isUrdu ? 'اپنی آمدنی بڑھائیں!' : 'Apni aamdani\nbarhao!',
                badge: 'New',
                gradient: const [Color(0xFFDCFCE7), Color(0xFFECFDF5)],
                icon: Icons.payments_rounded,
                iconColor: ProTheme.emeraldDark,
                onTap: () => _openStoryDialog(
                  context,
                  title: 'Keep 100% of Every Repair',
                  body:
                      '1. Keep bottom-left Active ON during peak hours (11am–7pm).\n2. Bid within the 10-second ring turn for Priority boost.\n3. Activate a Rs. 1,499 monthly pass so UstadPlace takes 0% per-job commission!',
                ),
              ),
              const SizedBox(width: 10),
              _StoryCard(
                title: isUrdu ? 'English Mode' : 'اردو میں\nUstadPlace Pro',
                badge: 'New',
                gradient: const [Color(0xFFE0F2FE), Color(0xFFF3E8FF)],
                icon: Icons.translate_rounded,
                iconColor: ProTheme.obsidian,
                onTap: onToggleLanguage,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        Card(
          child: Column(
            children: [
              _InboxRow(
                icon: Icons.pan_tool_rounded,
                circleColor: ProTheme.emeraldDark,
                title: isUrdu ? 'سپورٹ چیٹ' : 'Support',
                subtitle: '24/7 WhatsApp & ticket resolution',
                onTap: () => _openSupportSheet(context),
              ),
              const Divider(height: 1, indent: 68),
              _InboxRow(
                icon: Icons.account_balance_wallet_rounded,
                circleColor: ProTheme.amber,
                title: 'Zero-Commission Pass Desk',
                subtitle: worker.passDaysLeft > 0
                    ? '${worker.passDaysLeft} days remaining · NayaPay / JazzCash'
                    : 'Pass expired — tap to activate 0% cut',
                badgeCount: worker.passDaysLeft == 0 ? 1 : 0,
                onTap: onOpenWallet,
              ),
              const Divider(height: 1, indent: 68),
              _InboxRow(
                icon: Icons.campaign_rounded,
                circleColor: ProTheme.emerald,
                title: isUrdu ? 'پرو اپڈیٹس' : 'Pro news',
                subtitle:
                    'Sequential 10-sec dispatch active in ${zoneLabel(worker.neighborhoodId, isUrdu)}',
                onTap: () => _openStoryDialog(
                  context,
                  title: 'UstadPlace Pro Dispatch News',
                  body:
                      'Priority order rings now notify the highest-rated online specialist within 15 km for 10 seconds before escalating. Keep GPS and notifications enabled!',
                ),
              ),
              const Divider(height: 1, indent: 68),
              _InboxRow(
                icon: issues.isEmpty
                    ? Icons.verified_user_rounded
                    : Icons.warning_amber_rounded,
                circleColor:
                    issues.isEmpty ? ProTheme.emeraldDark : ProTheme.crimson,
                title: isUrdu ? 'اکاؤنٹ انتباہات' : 'Warnings & KYC Checks',
                subtitle: issues.isEmpty
                    ? 'KYC Verified & Account Clear — ready for orders'
                    : '${issues.length} item(s) need attention',
                badgeCount: issues.length,
                onTap: () {
                  if (issues.isEmpty) {
                    _openStoryDialog(
                      context,
                      title: 'KYC Verified & All Checks Clear',
                      body:
                          'Your CNIC & Live Selfie KYC is approved (${worker.kycStatus}) and your account has no warnings. Toggle the Online/Offline switch in the top header whenever you are ready to go online.',
                    );
                  } else {
                    onOpenKyc();
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StoryCard extends StatelessWidget {
  final String title;
  final String badge;
  final List<Color> gradient;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _StoryCard({
    required this.title,
    required this.badge,
    required this.gradient,
    required this.icon,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 122,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ProTheme.crimson,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Center(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: Icon(icon, size: 38, color: iconColor),
              ),
            ),
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: ProTheme.inkPrimary,
                  height: 1.15,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InboxRow extends StatelessWidget {
  final IconData icon;
  final Color circleColor;
  final String title;
  final String subtitle;
  final int badgeCount;
  final VoidCallback onTap;

  const _InboxRow({
    required this.icon,
    required this.circleColor,
    required this.title,
    required this.subtitle,
    this.badgeCount = 0,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: CircleAvatar(
        radius: 22,
        backgroundColor: circleColor,
        child: Icon(icon, color: Colors.white, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      subtitle: Text(
        subtitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: ProTheme.crimson,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$badgeCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: ProTheme.inkMuted),
        ],
      ),
    );
  }
}
