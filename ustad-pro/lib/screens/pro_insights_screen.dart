import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/pro_models.dart';
import '../theme/pro_theme.dart';

/// Performance Insights screen for Ustad Pro (inspired by Insights.dc.html).
/// Updated strictly for PRD v1.1 (no advance quote tips) and locked brand tokens.
class ProInsightsScreen extends StatelessWidget {
  final ProWorkerProfile worker;
  final bool isUrdu;

  const ProInsightsScreen({
    super.key,
    required this.worker,
    this.isUrdu = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final border = isDark ? const Color(0xFF27272A) : ProTheme.borderHairline;
    final muted = isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted;

    final completed = worker.completedJobs;
    final target = completed < 25 ? 25 : (completed < 100 ? 100 : 200);
    final progress = (completed / target).clamp(0.12, 1.0);
    final pct = (progress * 100).round();
    final level = completed >= 100
        ? 'Platinum'
        : completed >= 25
            ? 'Gold'
            : 'Silver';
    final nextLevel = completed >= 100
        ? 'Top Ustad'
        : completed >= 25
            ? 'Platinum'
            : 'Gold';
    final remaining = math.max(0, target - completed);

    final tips = [
      (
        icon: Icons.timer_outlined,
        title: isUrdu ? '5 منٹ میں جواب دیں' : 'Respond within 5 minutes',
        body: isUrdu
            ? 'تیز جواب دینے پر گاہک آپ کو پہلے منتخب کرتے ہیں۔'
            : 'Fast Accept responses put you higher on the customer selection list.',
      ),
      (
        icon: Icons.handshake_outlined,
        title: isUrdu ? 'معائنے کے بعد صاف قیمت طے کریں' : 'Agree clearly after inspection',
        body: isUrdu
            ? 'کام شروع کرنے سے پہلے واضح طے شدہ قیمت اور تفصیل بھیجیں۔'
            : 'Send a clear agreed-price message with scope before starting paid work.',
      ),
      (
        icon: Icons.star_outline_rounded,
        title: isUrdu ? 'ہر کام کے بعد ریویو حاصل کریں' : 'Earn 5-star reviews',
        body: isUrdu
            ? 'صاف کام اور بروقت پہنچنے سے آپ کی ریٹنگ بڑھتی ہے۔'
            : 'Arrive on time, submit clean final receipts, and delight customers.',
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(isUrdu ? 'کارکردگی' : 'Performance'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: ProTheme.brandInk,
                borderRadius: BorderRadius.circular(22),
                border: isDark ? Border.all(color: const Color(0xFF334155)) : null,
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    height: 92,
                    child: CustomPaint(
                      painter: _ProgressRingPainter(progress: progress),
                      child: Center(
                        child: Text(
                          '$pct%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            fontFeatures: ProTheme.tabular,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Your level',
                          style: TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          level,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          remaining == 0
                              ? 'Top tier unlocked'
                              : '$remaining more jobs to reach $nextLevel',
                          style: const TextStyle(
                            color: Color(0xFF5EEAD4),
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.55,
              children: [
                _MetricCard(
                  label: 'Rating',
                  value: worker.rating.toStringAsFixed(1),
                  note: '${worker.reviewCount} reviews',
                  accent: ProTheme.brandTeal,
                ),
                _MetricCard(
                  label: 'Jobs done',
                  value: '${worker.completedJobs}',
                  note: worker.kycStatus == 'verified'
                      ? 'Verified'
                      : 'Pending KYC',
                  accent: ProTheme.emeraldDark,
                ),
                const _MetricCard(
                  label: 'Reply time',
                  value: '~3 min',
                  note: 'Goal < 5 min',
                  accent: ProTheme.brandTeal,
                ),
                const _MetricCard(
                  label: 'Payment mode',
                  value: 'Cash',
                  note: 'Receipt tracked',
                  accent: ProTheme.inkMuted,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'HOW TO RANK HIGHER',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: muted,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: Column(
                children: List.generate(tips.length, (i) {
                  final t = tips[i];
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: ProTheme.brandTeal
                                    .withValues(alpha: isDark ? 0.22 : 0.14),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                t.icon,
                                size: 17,
                                color: isDark
                                    ? const Color(0xFF5EEAD4)
                                    : const Color(0xFF0F766E),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    t.title,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    t.body,
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (i != tips.length - 1)
                        Divider(height: 1, color: border),
                    ],
                  );
                }),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final String note;
  final Color accent;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.note,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF18181B) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0xFF27272A) : ProTheme.borderHairline,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              fontFeatures: ProTheme.tabular,
            ),
          ),
          Text(
            note,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFF5EEAD4) : accent,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  final double progress;
  _ProgressRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 8;
    final bgPaint = Paint()
      ..color = const Color(0xFF334155)
      ..strokeWidth = 9
      ..style = PaintingStyle.stroke;
    final fgPaint = Paint()
      ..color = const Color(0xFF5EEAD4)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawCircle(center, radius, bgPaint);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
