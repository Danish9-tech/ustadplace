import 'package:flutter/material.dart';
import '../design/astryx_flutter.dart';
import '../models/marketplace_models.dart';
import '../theme/ustad_theme.dart';
import 'post_job_screen.dart';
import 'receipt_history_screen.dart';

/// Meta Astryx-inspired Customer Experience Hub (Frame-First, PRD v1.1).
/// Strictly locked to UstadPlace brand colors, Plus Jakarta Sans typography,
/// concentric radii, borderless sections, and edge-to-edge hairline rows.
/// Honors both Light and Dark mode toggles.
class AstryxCustomerHub extends StatelessWidget {
  final String zoneId;
  final double lat;
  final double lng;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final bool isUrdu;
  final VoidCallback onToggleLanguage;

  const AstryxCustomerHub({
    super.key,
    required this.zoneId,
    required this.lat,
    required this.lng,
    required this.isDark,
    required this.onToggleTheme,
    required this.isUrdu,
    required this.onToggleLanguage,
  });

  void _openPostJob(BuildContext context, TradeCategory trade) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PostJobScreen(
          initialTrade: trade,
          zoneId: zoneId,
          lat: lat,
          lng: lng,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = dark ? const Color(0xFF94A3B8) : UstadTheme.slateMuted;

    final trades = [
      (TradeCategory.electrician, Icons.bolt_rounded, 'Electrician', 'بجلی'),
      (TradeCategory.plumber, Icons.water_drop_outlined, 'Plumber', 'پلمبر'),
      (TradeCategory.acTech, Icons.ac_unit_rounded, 'AC Repair', 'اے سی'),
      (TradeCategory.carpenter, Icons.handyman_outlined, 'Carpenter', 'بڑھئی'),
      (TradeCategory.painter, Icons.format_paint_outlined, 'Painter', 'پینٹر'),
      (TradeCategory.sanitary, Icons.plumbing_rounded, 'Sanitary', 'سینیٹری'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('UstadPlace'),
        actions: [
          IconButton(
            tooltip: isUrdu ? 'Switch to English' : 'اردو میں دیکھیں',
            onPressed: onToggleLanguage,
            icon: const Icon(Icons.translate_rounded),
          ),
          IconButton(
            tooltip: dark ? 'Switch to Light mode' : 'Switch to Dark mode',
            onPressed: onToggleTheme,
            icon: Icon(
              dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: AstryxContentColumn(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AstryxSpace.s8),
            children: [
              // Concentric Hero Surface (Astryx container=16, padding=16)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AstryxSpace.s4,
                  AstryxSpace.s3,
                  AstryxSpace.s4,
                  0,
                ),
                child: AstryxHeroSurface(
                  outerRadius: AstryxShape.container,
                  padding: const EdgeInsets.all(AstryxSpace.s5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const AstryxPill(
                        label: 'Inspect first · Zero advance bid',
                        accent: UstadTheme.emerald,
                        icon: Icons.verified_outlined,
                      ),
                      const SizedBox(height: AstryxSpace.s3),
                      Text(
                        isUrdu
                            ? 'آج گھر میں کیا ٹھیک کروانا ہے؟'
                            : 'Need a trusted Ustad today?',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: AstryxSpace.s1_5),
                      Text(
                        isUrdu
                            ? 'معائنے کے بعد قیمت طے کریں اور محفوظ ڈیجیٹل رسید پائیں۔'
                            : 'Agree on price after physical inspection and receive a permanent cash receipt.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: const Color(0xFFCBD5E1),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: AstryxSpace.s4),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: const Color(0xFF0F766E),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(50),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                AstryxShape.element,
                              ),
                            ),
                          ),
                          onPressed: () =>
                              _openPostJob(context, TradeCategory.electrician),
                          icon: const Icon(Icons.add_circle_outline_rounded),
                          label: Text(
                            isUrdu ? 'نئی درخواست بھیجیں' : 'Request a service',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Borderless Astryx Section: Edge-to-edge services list (no card soup!)
              AstryxSection(
                label: isUrdu ? 'خدمات' : 'Services',
                child: AstryxListGroup(
                  children: trades.map((t) {
                    return AstryxListRow(
                      icon: t.$2,
                      iconColor: UstadTheme.brandTeal,
                      title: isUrdu ? t.$4 : t.$3,
                      subtitle: isUrdu
                          ? 'فوری معائنہ · کوئی ایڈوانس ریٹ نہیں'
                          : 'On-site inspection · Pay cash after receipt',
                      onTap: () => _openPostJob(context, t.$1),
                    );
                  }).toList(),
                ),
              ),

              // Borderless Astryx Section: Trust & Records
              AstryxSection(
                label: isUrdu ? 'ریکارڈ اور تحفظ' : 'Records & workflow',
                child: AstryxListGroup(
                  children: [
                    AstryxListRow(
                      icon: Icons.receipt_long_outlined,
                      iconColor: UstadTheme.emeraldDark,
                      title: isUrdu ? 'رسید ہسٹری' : 'Digital receipt history',
                      subtitle: 'Permanent itemized cash receipts',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ReceiptHistoryScreen(),
                        ),
                      ),
                    ),
                    AstryxListRow(
                      icon: Icons.handshake_outlined,
                      iconColor: UstadTheme.brandTeal,
                      title: 'Price agreement protection',
                      subtitle: 'Work starts only after your explicit approval',
                      trailing: Text(
                        'PRD v1.1',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
