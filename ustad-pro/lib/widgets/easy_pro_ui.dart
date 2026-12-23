import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/pro_models.dart';
import '../theme/pro_theme.dart';

/// Tactile press/release scale wrapper inspired by 21ar/open-ui (Cash App 2858088679).
/// Respects MediaQuery.disableAnimationsOf(context) for reduced-motion accessibility.
class TactileScaleButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final BorderRadius? borderRadius;

  const TactileScaleButton({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.96,
    this.borderRadius,
  });

  @override
  State<TactileScaleButton> createState() => _TactileScaleButtonState();
}

class _TactileScaleButtonState extends State<TactileScaleButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || !mounted) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final enabled = widget.onTap != null;
    final scale = (enabled && _pressed && !reduceMotion)
        ? widget.pressedScale
        : 1.0;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _setPressed(true) : null,
      onTapUp: enabled ? (_) => _setPressed(false) : null,
      onTapCancel: enabled ? () => _setPressed(false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onTap?.call();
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

/// Mega unmistakable ONLINE / OFFLINE duty toggle (56dp min height).
/// Adapts Cash App lock/state-confirmation pattern (1183069635): single anchor,
/// clear color shift, spinner guard against duplicate taps.
class EasyDutyTogglePill extends StatefulWidget {
  final bool isOnline;
  final bool isBusy;
  final bool isUrdu;
  final VoidCallback onToggle;

  const EasyDutyTogglePill({
    super.key,
    required this.isOnline,
    required this.onToggle,
    this.isBusy = false,
    this.isUrdu = false,
  });

  @override
  State<EasyDutyTogglePill> createState() => _EasyDutyTogglePillState();
}

class _EasyDutyTogglePillState extends State<EasyDutyTogglePill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final bgColor =
        widget.isOnline ? ProTheme.emeraldDark : ProTheme.offlineSlate;
    final label = widget.isOnline
        ? (widget.isUrdu ? 'آن لائن · کام مل رہا ہے' : 'ONLINE · Ready for jobs')
        : (widget.isUrdu ? 'آف لائن · بند ہے' : 'OFFLINE · Tap to start');

    return Semantics(
      button: true,
      toggled: widget.isOnline,
      label: label,
      child: TactileScaleButton(
        onTap: widget.isBusy ? null : widget.onToggle,
        child: AnimatedContainer(
          duration: reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(ProTheme.pillRadius),
            boxShadow: [
              BoxShadow(
                color: bgColor.withValues(alpha: 0.35),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.isBusy)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              else if (widget.isOnline && !reduceMotion)
                AnimatedBuilder(
                  animation: _pulseCtrl,
                  builder: (_, __) {
                    final s = 0.85 + (_pulseCtrl.value * 0.3);
                    return Transform.scale(
                      scale: s,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.white.withValues(alpha: 0.65),
                              blurRadius: 8 * _pulseCtrl.value,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                )
              else
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: widget.isOnline ? Colors.white : Colors.white54,
                    shape: BoxShape.circle,
                  ),
                ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                widget.isOnline
                    ? Icons.power_settings_new_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Zero-typing, one-tap PKR Quote Sheet for low-literacy technicians.
/// Adapts Uber card-picker morph (1466726810): selecting presets updates the
/// primary CTA immediately (`SEND QUOTE · PKR X`).
class EasyOneTapQuoteSheet extends StatefulWidget {
  final ProJobItem job;
  final int initialAmount;
  final bool isUrdu;
  final Future<String?> Function({
    required int laborPkr,
    required int etaMinutes,
    required String workScope,
  }) onSubmit;

  const EasyOneTapQuoteSheet({
    super.key,
    required this.job,
    required this.initialAmount,
    required this.isUrdu,
    required this.onSubmit,
  });

  @override
  State<EasyOneTapQuoteSheet> createState() => _EasyOneTapQuoteSheetState();
}

class _EasyOneTapQuoteSheetState extends State<EasyOneTapQuoteSheet> {
  static const List<int> _presets = [500, 800, 1200, 1500, 2000];
  static const List<int> _etaOptions = [15, 30, 60];

  late int _amount;
  int _etaMins = 30;
  String _selectedScopeEn = 'Check & repair on site';
  bool _showNoteBox = false;
  bool _submitting = false;
  String? _error;
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _amount = widget.initialAmount.clamp(300, 50000);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _stepAmount(int delta) {
    HapticFeedback.selectionClick();
    setState(() {
      _amount = (_amount + delta).clamp(300, 50000);
    });
  }

  Future<void> _send() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final note = _noteCtrl.text.trim();
    final scope = note.isNotEmpty ? note : _selectedScopeEn;
    final err = await widget.onSubmit(
      laborPkr: _amount,
      etaMinutes: _etaMins,
      workScope: scope,
    );
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _submitting = false;
        _error = err;
      });
      return;
    }
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final onSurfaceVar = Theme.of(context).colorScheme.onSurfaceVariant;
    final scopes = widget.isUrdu
        ? const [
            ('Check & repair on site', 'موقع پر دیکھ کر مرمت'),
            ('Inspection only', 'صرف چیکنگ'),
            ('Repair + parts extra', 'مرمت + سامان الگ'),
          ]
        : const [
            ('Check & repair on site', 'Check & repair on site'),
            ('Inspection only', 'Inspection only'),
            ('Repair + parts extra', 'Repair + parts extra'),
          ];

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            Text(
              widget.isUrdu ? 'اپنا ریٹ منتخب کریں' : 'Pick your price',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: onSurface,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.isUrdu ? widget.job.titleUr : widget.job.titleEn,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                color: onSurfaceVar,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),

            // Giant PKR Counter with -100 / +100 buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Semantics(
                    button: true,
                    label: 'Decrease price by 100 rupees',
                    child: IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        minimumSize: const Size(52, 52),
                      ),
                      onPressed: () => _stepAmount(-100),
                      icon: const Icon(Icons.remove_rounded, size: 28),
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        'PKR $_amount',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                          color: onSurface,
                          fontFeatures: ProTheme.tabular,
                        ),
                      ),
                      Text(
                        widget.isUrdu ? '0% کمیشن — پورا آپ کا' : '0% cut — you keep all',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: ProTheme.emeraldDark,
                        ),
                      ),
                    ],
                  ),
                  Semantics(
                    button: true,
                    label: 'Increase price by 100 rupees',
                    child: IconButton.filledTonal(
                      style: IconButton.styleFrom(
                        minimumSize: const Size(52, 52),
                      ),
                      onPressed: () => _stepAmount(100),
                      icon: const Icon(Icons.add_rounded, size: 28),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // One-tap preset PKR pills
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: _presets.map((p) {
                final selected = _amount == p;
                return ChoiceChip(
                  label: Text(
                    'Rs $p',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontFeatures: ProTheme.tabular,
                      color: selected ? Colors.white : onSurface,
                    ),
                  ),
                  selected: selected,
                  selectedColor: const Color(0xFF0F766E),
                  showCheckmark: false,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _amount = p);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // One-tap ETA chips
            Text(
              widget.isUrdu ? 'کتنی دیر میں پہنچیں گے؟' : 'Arrival time',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: _etaOptions.map((mins) {
                final selected = _etaMins == mins;
                final label = mins == 60
                    ? (widget.isUrdu ? '1 گھنٹہ' : '1 hr')
                    : (widget.isUrdu ? '$mins منٹ' : '$mins min');
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: mins == _etaOptions.last ? 0 : 8,
                    ),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: selected ? Colors.white : onSurface,
                          ),
                        ),
                      ),
                      selected: selected,
                      selectedColor: ProTheme.brandInk,
                      showCheckmark: false,
                      onSelected: (_) {
                        HapticFeedback.selectionClick();
                        setState(() => _etaMins = mins);
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // One-tap quick work scope chips (no typing required)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: scopes.map((item) {
                final selected = _selectedScopeEn == item.$1;
                return ChoiceChip(
                  label: Text(
                    item.$2,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.white : onSurface,
                    ),
                  ),
                  selected: selected,
                  selectedColor: ProTheme.brandTeal,
                  showCheckmark: false,
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    setState(() => _selectedScopeEn = item.$1);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            // Optional note toggle (hidden by default to reduce clutter)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => setState(() => _showNoteBox = !_showNoteBox),
                icon: Icon(
                  _showNoteBox
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.edit_note_rounded,
                  size: 18,
                ),
                label: Text(
                  widget.isUrdu ? 'اضافی نوٹ لکھیں (اختیاری)' : 'Add note (optional)',
                ),
              ),
            ),
            if (_showNoteBox) ...[
              TextField(
                controller: _noteCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: widget.isUrdu
                      ? 'مثلاً: سامان الگ ہوگا'
                      : 'e.g. Parts billed separately',
                ),
              ),
              const SizedBox(height: 8),
            ],

            if (_error != null) ...[
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: ProTheme.crimsonSoftBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _error!,
                  style: const TextStyle(
                    color: ProTheme.crimson,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],

            // Big 56dp morphing primary CTA
            TactileScaleButton(
              onTap: _submitting ? null : _send,
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F766E),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: _submitting ? null : _send,
                  icon: _submitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 20),
                  label: Text(
                    _submitting
                        ? (widget.isUrdu ? 'بھیج رہے ہیں...' : 'Sending...')
                        : (widget.isUrdu
                            ? 'ریٹ بھیجیں · PKR $_amount'
                            : 'SEND QUOTE · PKR $_amount'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Visual 3-Step Active Job Bar replacing complex progress sliders.
/// Step 1: On the way (33%) -> Step 2: Arrived (66%) -> Step 3: Done (100%).
class EasyActiveJobStepper extends StatelessWidget {
  final int progressPct;
  final bool isUrdu;
  final void Function(int targetPct) onStepTap;

  const EasyActiveJobStepper({
    super.key,
    required this.progressPct,
    required this.isUrdu,
    required this.onStepTap,
  });

  @override
  Widget build(BuildContext context) {
    final steps = [
      (
        pct: 33,
        icon: Icons.directions_bike_rounded,
        label: isUrdu ? 'راستے میں' : 'On the way',
      ),
      (
        pct: 66,
        icon: Icons.location_on_rounded,
        label: isUrdu ? 'پہنچ گیا' : 'Arrived',
      ),
      (
        pct: 100,
        icon: Icons.check_circle_rounded,
        label: isUrdu ? 'کام مکمل' : 'Done · Cash',
      ),
    ];

    return Row(
      children: List.generate(steps.length, (i) {
        final step = steps[i];
        final done = progressPct >= step.pct;
        final bg = done
            ? ProTheme.emeraldDark
            : Theme.of(context).colorScheme.surfaceContainerHighest;
        final fg = done
            ? Colors.white
            : Theme.of(context).colorScheme.onSurfaceVariant;

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == steps.length - 1 ? 0 : 8),
            child: Semantics(
              button: true,
              selected: done,
              label: step.label,
              child: TactileScaleButton(
                onTap: () => onStepTap(step.pct),
                child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 64),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(step.icon, size: 22, color: fg),
                      const SizedBox(height: 4),
                      Text(
                        step.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: fg,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
