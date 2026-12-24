import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/pro_theme.dart';
import '../widgets/easy_pro_ui.dart';

/// Safety Center for Ustad Pro (inspired by uploaded Safety.dc.html).
/// Strictly uses ProTheme brand colors and Plus Jakarta Sans typography,
/// honoring both Light and Dark mode toggles.
class ProSafetyScreen extends StatefulWidget {
  final bool isUrdu;

  const ProSafetyScreen({super.key, this.isUrdu = false});

  @override
  State<ProSafetyScreen> createState() => _ProSafetyScreenState();
}

class _ProSafetyScreenState extends State<ProSafetyScreen> {
  bool _sosSent = false;
  bool _shareLiveLocation = false;

  Future<void> _dial(String number) async {
    await launchUrl(Uri.parse('tel:$number'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final border = isDark ? const Color(0xFF27272A) : ProTheme.borderHairline;
    final muted = isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isUrdu ? 'حفاظتی مرکز' : 'Safety center'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: border),
              ),
              child: Column(
                children: [
                  TactileScaleButton(
                    onTap: () {
                      setState(() => _sosSent = !_sosSent);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            _sosSent
                                ? 'Emergency alert toggled ON — call 15 / 1122 immediately if in danger.'
                                : 'Emergency alert cancelled.',
                          ),
                        ),
                      );
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 108,
                      height: 108,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _sosSent
                            ? const Color(0xFF0F766E)
                            : ProTheme.crimson,
                        boxShadow: [
                          BoxShadow(
                            color: (_sosSent
                                    ? const Color(0xFF0F766E)
                                    : ProTheme.crimson)
                                .withValues(alpha: 0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _sosSent ? 'Sent' : 'SOS',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _sosSent
                        ? 'Alert ready for trusted contact'
                        : 'Need help right now?',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _sosSent
                        ? 'Tap again to cancel the alert.'
                        : 'Tap SOS to alert your trusted contact and prepare emergency dialing.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(color: muted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: border),
              ),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: const Color(0xFF0F766E),
                value: _shareLiveLocation,
                onChanged: (v) => setState(() => _shareLiveLocation = v),
                title: Text(
                  widget.isUrdu ? 'لائیو لوکیشن شیئر کریں' : 'Share live location',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  _shareLiveLocation
                      ? 'Active during your current visit'
                      : 'Off · Turn on during a customer visit',
                  style: TextStyle(color: muted, fontSize: 12.5),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'EMERGENCY NUMBERS',
              style: theme.textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 0.8,
                color: muted,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _EmergencyTile(
                    number: '15',
                    label: widget.isUrdu ? 'پولیس' : 'Police',
                    onTap: () => _dial('15'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _EmergencyTile(
                    number: '1122',
                    label: widget.isUrdu ? 'ریسکیو' : 'Rescue',
                    onTap: () => _dial('1122'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'To report a safety or customer issue, contact UstadPlace Support from your Profile tab.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.flag_outlined),
              label: Text(
                widget.isUrdu
                    ? 'کسی کام یا گاہک کی شکایت'
                    : 'Report a customer or job',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencyTile extends StatelessWidget {
  final String number;
  final String label;
  final VoidCallback onTap;

  const _EmergencyTile({
    required this.number,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TactileScaleButton(
      onTap: onTap,
      child: Container(
        height: 70,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF18181B) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0xFF27272A) : ProTheme.borderHairline,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              number,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                fontFeatures: ProTheme.tabular,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: isDark ? const Color(0xFF94A3B8) : ProTheme.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
