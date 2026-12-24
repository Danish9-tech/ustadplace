import 'package:flutter/material.dart';
import '../theme/pro_theme.dart';

/// Availability & Break Mode screen for Ustad Pro (inspired by Schedule.dc.html).
class ProScheduleScreen extends StatefulWidget {
  final bool isUrdu;

  const ProScheduleScreen({super.key, this.isUrdu = false});

  @override
  State<ProScheduleScreen> createState() => _ProScheduleScreenState();
}

class _ProScheduleScreenState extends State<ProScheduleScreen> {
  bool _breakMode = false;
  final Set<String> _activeDays = {'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'};
  String _shift = '9:00 AM – 8:00 PM';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final border = isDark ? const Color(0xFF27272A) : ProTheme.borderHairline;
    final muted = isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted;

    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const shifts = [
      '8:00 AM – 4:00 PM',
      '9:00 AM – 8:00 PM',
      '12:00 PM – 10:00 PM',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isUrdu ? 'دستیابی اور وقفہ' : 'Availability'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _breakMode ? ProTheme.amber : border,
                ),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: ProTheme.amber,
                value: _breakMode,
                onChanged: (v) => setState(() => _breakMode = v),
                title: Text(
                  widget.isUrdu ? 'وقفہ موڈ (30 منٹ)' : 'Break mode',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _breakMode
                      ? 'Paused — new job rings muted temporarily'
                      : 'Take a short break without losing your daily streak',
                  style: TextStyle(color: muted, fontSize: 12.5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'WORKING DAYS',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: muted,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: days.map((d) {
                final selected = _activeDays.contains(d);
                return FilterChip(
                  selected: selected,
                  label: Text(
                    d,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  selectedColor: ProTheme.brandTeal.withValues(alpha: 0.18),
                  checkmarkColor: const Color(0xFF0F766E),
                  onSelected: (v) {
                    setState(() {
                      if (v) {
                        _activeDays.add(d);
                      } else {
                        _activeDays.remove(d);
                      }
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text(
              'PREFERRED HOURS',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: muted,
              ),
            ),
            const SizedBox(height: 10),
            ...shifts.map(
              (s) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => setState(() => _shift = s),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _shift == s ? ProTheme.brandTeal : border,
                        width: _shift == s ? 1.6 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _shift == s
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: _shift == s ? ProTheme.brandTeal : muted,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          s,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontFeatures: ProTheme.tabular,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF0F766E),
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Schedule saved: ${_activeDays.length} days · $_shift',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.check_rounded),
              label: Text(widget.isUrdu ? 'محفوظ کریں' : 'Save availability'),
            ),
          ],
        ),
      ),
    );
  }
}
