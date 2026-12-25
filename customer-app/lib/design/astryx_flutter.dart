import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/ustad_theme.dart';

/// Meta Astryx-inspired Flutter design tokens & frame-first primitives.
/// Translates Astryx's 4dp spacing rhythm, concentric radius math, tiered elevation,
/// and borderless Section + edge-to-edge ListRow grammar directly into native Flutter.
///
/// Strictly locked to UstadPlace brand colors & Plus Jakarta Sans typography.
abstract final class AstryxSpace {
  static const double s0 = 0;
  static const double s0_5 = 2;
  static const double s1 = 4;
  static const double s1_5 = 6;
  static const double s2 = 8;
  static const double s3 = 12;
  static const double s4 = 16;
  static const double s5 = 20;
  static const double s6 = 24;
  static const double s8 = 32;
  static const double s12 = 48;
}

abstract final class AstryxShape {
  static const double none = 0;
  static const double inner = 8;
  static const double element = 12;
  static const double container = 16;
  static const double chat = 28;
  static const double page = 32;
  static const double full = 9999;

  /// Astryx concentric radius formula: max(0, outerRadius - padding).
  static double nested(double outerRadius, double padding) =>
      math.max(0, outerRadius - padding);
}

abstract final class AstryxElevation {
  static List<BoxShadow> tierBase(bool isDark) => isDark
      ? const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x0A0F172A),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ];

  static List<BoxShadow> tierMenu(bool isDark) => isDark
      ? const [
          BoxShadow(
            color: Color(0x52000000),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ]
      : const [
          BoxShadow(
            color: Color(0x140F172A),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ];
}

/// Frame-first content column constraint (Astryx caps readable columns at 640px).
class AstryxContentColumn extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const AstryxContentColumn({
    super.key,
    required this.child,
    this.maxWidth = 640,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: padding == null ? child : Padding(padding: padding!, child: child),
      ),
    );
  }
}

/// Borderless grouping unit — Astryx's default alternative to "card soup".
class AstryxSection extends StatelessWidget {
  final String label;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry margin;

  const AstryxSection({
    super.key,
    required this.label,
    this.trailing,
    required this.child,
    this.margin = const EdgeInsets.only(top: AstryxSpace.s6),
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF94A3B8) : UstadTheme.slateMuted;
    return Padding(
      padding: margin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AstryxSpace.s4),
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
          const SizedBox(height: AstryxSpace.s2),
          child,
        ],
      ),
    );
  }
}

/// Edge-to-edge hairline-separated row surface (replaces stacks of individual cards).
class AstryxListGroup extends StatelessWidget {
  final List<Widget> children;

  const AstryxListGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = isDark ? const Color(0xFF111827) : UstadTheme.surfaceCard;
    final hairline =
        isDark ? const Color(0xFF27272A) : UstadTheme.borderHairline;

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
                thickness: 1,
                indent: AstryxSpace.s4,
                endIndent: AstryxSpace.s4,
                color: hairline,
              ),
          ],
        ],
      ),
    );
  }
}

/// Single clean edge-to-edge interactive row with tactile press feedback.
class AstryxListRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  const AstryxListRow({
    super.key,
    required this.icon,
    this.iconColor = UstadTheme.brandTeal,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final muted = isDark ? const Color(0xFF94A3B8) : UstadTheme.slateMuted;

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
            horizontal: AstryxSpace.s4,
            vertical: AstryxSpace.s3,
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: isDark ? 0.2 : 0.11),
                  borderRadius: BorderRadius.circular(AstryxShape.inner),
                ),
                child: Icon(icon, size: 19, color: iconColor),
              ),
              const SizedBox(width: AstryxSpace.s3),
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
                      const SizedBox(height: AstryxSpace.s0_5),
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

/// Reserved strictly for high-signal hero widgets (concentric radius applied).
class AstryxHeroSurface extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final double outerRadius;

  const AstryxHeroSurface({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding = const EdgeInsets.all(AstryxSpace.s4),
    this.outerRadius = AstryxShape.container,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = backgroundColor ?? UstadTheme.brandInk;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(outerRadius),
        border: Border.all(
          color: isDark ? const Color(0xFF334155) : const Color(0x14FFFFFF),
          width: 1,
        ),
        boxShadow: AstryxElevation.tierMenu(isDark),
      ),
      child: child,
    );
  }
}

/// Compact pill chip using Astryx full-radius & semantic brand tokens.
class AstryxPill extends StatelessWidget {
  final String label;
  final Color accent;
  final IconData? icon;

  const AstryxPill({
    super.key,
    required this.label,
    required this.accent,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AstryxSpace.s2 + 2,
        vertical: AstryxSpace.s1,
      ),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.20 : 0.11),
        borderRadius: BorderRadius.circular(AstryxShape.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: isDark ? Colors.white : accent),
            const SizedBox(width: AstryxSpace.s1),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: isDark ? Colors.white : accent,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
