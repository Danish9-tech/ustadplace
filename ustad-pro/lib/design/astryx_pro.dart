import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/pro_theme.dart';

/// Meta Astryx-inspired Flutter design tokens & frame-first primitives for Ustad Pro.
/// Strictly locked to ProTheme brand colors & Plus Jakarta Sans typography.
abstract final class ProAstryxSpace {
  static const double s0_5 = 2;
  static const double s1 = 4;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
}

abstract final class ProAstryxShape {
  static const double inner = 8;
  static const double element = 12;
  static const double container = 16;
  static const double chat = 28;
  static const double page = 32;
  static const double full = 9999;

  /// Concentric radius calculation: max(0, outerRadius - padding).
  static double nested(double outerRadius, double padding) =>
      math.max(0, outerRadius - padding);
}

/// Frame-first readable column (capped at 640px for crisp tablet/web framing).
class ProAstryxColumn extends StatelessWidget {
  final Widget child;
  final double maxWidth;

  const ProAstryxColumn({
    super.key,
    required this.child,
    this.maxWidth = 640,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// Borderless grouping unit — Astryx's default alternative to stacked bordered cards.
class ProAstryxSection extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final Widget child;

  const ProAstryxSection({
    super.key,
    required this.label,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted;
    return Padding(
      padding: const EdgeInsets.only(top: ProAstryxSpace.s6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: ProAstryxSpace.s4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    label.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: muted,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
          const SizedBox(height: ProAstryxSpace.s2),
          child,
        ],
      ),
    );
  }
}

/// Edge-to-edge hairline-divided list group (replaces card soup).
class ProAstryxListGroup extends StatelessWidget {
  final List<Widget> children;

  const ProAstryxListGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF111827) : Colors.white;
    final hairline =
        isDark ? const Color(0xFF27272A) : ProTheme.borderHairline;
    return Container(
      decoration: BoxDecoration(
        color: surface,
        border: Border.symmetric(
          horizontal: BorderSide(color: hairline, width: 1),
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1)
              Divider(
                height: 1,
                indent: ProAstryxSpace.s4,
                endIndent: ProAstryxSpace.s4,
                color: hairline,
              ),
          ],
        ],
      ),
    );
  }
}

class ProAstryxRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const ProAstryxRow({
    super.key,
    required this.icon,
    this.iconColor = ProTheme.brandTeal,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted;
    return InkWell(
      onTap: onTap == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              onTap!();
            },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: ProAstryxSpace.s4,
            vertical: ProAstryxSpace.s3,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isDark ? 0.2 : 0.11),
                  borderRadius: BorderRadius.circular(ProAstryxShape.inner),
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: ProAstryxSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: ProAstryxSpace.s0_5),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else if (onTap != null)
                Icon(Icons.chevron_right_rounded, color: muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
