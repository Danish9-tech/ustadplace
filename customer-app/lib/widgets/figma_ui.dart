import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/ustad_theme.dart';

/// Tactile press-scale button wrapper honoring system reduced-motion settings.
/// Uses zero off-brand colors or fonts — pure motion polish.
class FigmaPressScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final BorderRadius? borderRadius;

  const FigmaPressScale({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.97,
    this.borderRadius,
  });

  @override
  State<FigmaPressScale> createState() => _FigmaPressScaleState();
}

class _FigmaPressScaleState extends State<FigmaPressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onTap != null;
    final scale = (_pressed && enabled && !reduceMotion) ? widget.pressedScale : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: scale,
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Layered Figma-style surface card strictly using UstadTheme light/dark tokens.
class FigmaLayeredCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final Color? backgroundColor;
  final bool elevated;

  const FigmaLayeredCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = UstadTheme.cardRadius,
    this.borderColor,
    this.backgroundColor,
    this.elevated = true,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = backgroundColor ??
        (isDark ? const Color(0xFF18181B) : UstadTheme.surfaceCard);
    final border = borderColor ??
        (isDark ? const Color(0xFF27272A) : UstadTheme.borderHairline);

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border, width: 1),
        boxShadow: elevated
            ? (isDark
                ? const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 20,
                      offset: Offset(0, 8),
                    ),
                  ]
                : const [
                    BoxShadow(
                      color: Color(0x0A0F172A),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                    BoxShadow(
                      color: Color(0x0E0F172A),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ])
            : null,
      ),
      child: child,
    );
  }
}

/// Compact independent status pill for Job / Agreement / Receipt / Cash states.
class FigmaStatusPill extends StatelessWidget {
  final String label;
  final Color accent;
  final IconData? icon;

  const FigmaStatusPill({
    super.key,
    required this.label,
    required this.accent,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark
        ? accent.withValues(alpha: 0.18)
        : accent.withValues(alpha: 0.12);
    final border = accent.withValues(alpha: isDark ? 0.42 : 0.28);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(UstadTheme.pillRadius),
        border: Border.all(color: border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: accent),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: isDark ? Colors.white : accent,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.1,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft brand-tinted icon badge (Figma-style squircle container).
class FigmaIconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const FigmaIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 44,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.20 : 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: color.withValues(alpha: isDark ? 0.35 : 0.20),
          width: 1,
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: size * 0.50),
    );
  }
}

/// Subtle dashed perforated divider for immutable digital receipt cards.
class FigmaPerforatedDivider extends StatelessWidget {
  final double height;

  const FigmaPerforatedDivider({super.key, this.height = 1});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dashColor =
        isDark ? const Color(0xFF3F3F46) : UstadTheme.borderHairline;
    return LayoutBuilder(
      builder: (context, constraints) {
        final count = (constraints.maxWidth / 10).floor().clamp(8, 80);
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(
            count,
            (_) => Container(
              width: 5,
              height: height,
              decoration: BoxDecoration(
                color: dashColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Elevated bottom sheet handle bar.
class FigmaSheetHandle extends StatelessWidget {
  const FigmaSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10, bottom: 14),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF3F3F46) : const Color(0xFFCBD5E1),
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

/// Consistent section heading with optional trailing action.
class FigmaSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;

  const FigmaSectionTitle({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : UstadTheme.slateMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

/// Subtle animated pulse dot for live status indicators (reduced-motion safe).
class FigmaPulseDot extends StatefulWidget {
  final Color color;
  final double size;

  const FigmaPulseDot({
    super.key,
    required this.color,
    this.size = 10,
  });

  @override
  State<FigmaPulseDot> createState() => _FigmaPulseDotState();
}

class _FigmaPulseDotState extends State<FigmaPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      return Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
      );
    }
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.45 * (1 - _ctrl.value)),
              blurRadius: 8 * _ctrl.value + 2,
              spreadRadius: 3 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}
