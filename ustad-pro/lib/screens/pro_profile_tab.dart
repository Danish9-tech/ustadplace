import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/pro_config.dart';
import '../models/pro_models.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';
import 'pro_kyc_screen.dart';

class ProProfileTab extends StatefulWidget {
  final ProWorkerProfile worker;
  final List<ProDiagnosticIssue> issues;
  final bool isUrdu;
  final bool isDark;
  final VoidCallback onToggleLanguage;
  final VoidCallback onToggleDark;
  final VoidCallback onRefresh;
  final VoidCallback onSignedOut;

  const ProProfileTab({
    super.key,
    required this.worker,
    required this.issues,
    required this.isUrdu,
    required this.isDark,
    required this.onToggleLanguage,
    required this.onToggleDark,
    required this.onRefresh,
    required this.onSignedOut,
  });

  @override
  State<ProProfileTab> createState() => _ProProfileTabState();
}

class _ProProfileTabState extends State<ProProfileTab> {
  double _workRadiusKm = 8;
  bool _notificationsEnabled = true;
  String _langMode = 'English'; // English | اردو | Roman Urdu

  @override
  void initState() {
    super.initState();
    _langMode = widget.isUrdu ? 'اردو' : 'English';
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _workRadiusKm = prefs.getDouble('pro_work_radius_km') ?? 8;
      _notificationsEnabled = prefs.getBool('pro_notifications_enabled') ?? true;
    });
  }

  Future<void> _saveRadius(double km) async {
    setState(() => _workRadiusKm = km);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('pro_work_radius_km', km);
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pro_notifications_enabled', value);
  }

  String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .take(2)
        .toList();
    if (parts.isEmpty) return 'UP';
    return parts.map((p) => p[0].toUpperCase()).join();
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.worker;
    final isVerified = w.kycStatus == 'verified';
    final tradeLabel = ProConfig.tradeMeta(w.trade).labelEn;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
          children: [
            const Text(
              'Profile',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 14),

            // Profile Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: ProTheme.brandTeal,
                    child: Text(
                      _initials(w.fullName),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          w.fullName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$tradeLabel · ★ ${w.rating.toStringAsFixed(1)} · ${w.completedJobs} jobs',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: ProTheme.inkMuted,
                            fontFeatures: ProTheme.tabular,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () => Navigator.of(context)
                              .push(
                                MaterialPageRoute(
                                  builder: (_) => ProKycScreen(
                                    worker: w,
                                    isUrdu: widget.isUrdu,
                                    onSubmitted: widget.onRefresh,
                                  ),
                                ),
                              )
                              .then((_) => widget.onRefresh()),
                          borderRadius:
                              BorderRadius.circular(ProTheme.pillRadius),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isVerified
                                  ? ProTheme.onlineSoftBg
                                  : ProTheme.amberSoftBg,
                              borderRadius:
                                  BorderRadius.circular(ProTheme.pillRadius),
                              border: Border.all(
                                color: isVerified
                                    ? ProTheme.emerald.withValues(alpha: 0.4)
                                    : ProTheme.amber.withValues(alpha: 0.5),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isVerified
                                      ? Icons.verified_rounded
                                      : Icons.hourglass_top_rounded,
                                  size: 14,
                                  color: isVerified
                                      ? ProTheme.emeraldDark
                                      : ProTheme.amber,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  isVerified
                                      ? 'CNIC verified'
                                      : 'Verification pending',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: isVerified
                                        ? ProTheme.emeraldDark
                                        : Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Work radius Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Work radius',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${_workRadiusKm.round()} km',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: ProTheme.brandTeal,
                          fontFeatures: ProTheme.tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_workRadiusKm.round()} km around Gulistan-e-Johar',
                    style: const TextStyle(
                      fontSize: 12,
                      color: ProTheme.inkMuted,
                    ),
                  ),
                  Slider(
                    min: 2,
                    max: 20,
                    divisions: 18,
                    activeColor: ProTheme.brandTeal,
                    value: _workRadiusKm.clamp(2, 20),
                    onChanged: _saveRadius,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // App language Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'App language',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['English', 'اردو', 'Roman Urdu'].map((lang) {
                      final selected = _langMode == lang;
                      return ChoiceChip(
                        label: Text(lang),
                        selected: selected,
                        selectedColor: Theme.of(context).colorScheme.primary,
                          backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
                        labelStyle: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: selected ? Theme.of(context).colorScheme.onPrimary : Theme.of(context).colorScheme.onSurface,
                        ),
                        onSelected: (_) {
                          final shouldToggleLocale =
                              (lang == 'اردو' && !widget.isUrdu) ||
                                  (lang != 'اردو' && widget.isUrdu);
                          setState(() => _langMode = lang);
                          if (shouldToggleLocale) {
                            widget.onToggleLanguage();
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Settings List
            Container(
              decoration: ProTheme.cardDecoration(color: Theme.of(context).cardColor, borderColor: Theme.of(context).colorScheme.outlineVariant),
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text(
                      'Notifications',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Text(
                      'New repair alerts & customer chat messages',
                      style: TextStyle(fontSize: 12),
                    ),
                    activeThumbColor: ProTheme.brandTeal,
                    value: _notificationsEnabled,
                    onChanged: _toggleNotifications,
                  ),
                  const Divider(height: 1, color: ProTheme.borderHairline),
                  SwitchListTile(
                    title: const Text(
                      'Dark mode',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    activeThumbColor: ProTheme.brandTeal,
                    value: widget.isDark,
                    onChanged: (_) => widget.onToggleDark(),
                  ),
                  const Divider(height: 1, color: ProTheme.borderHairline),
                  ListTile(
                    leading: const Icon(
                      Icons.shield_outlined,
                      color: ProTheme.brandTeal,
                    ),
                    title: const Text(
                      'Safety and support',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => launchUrl(
                      Uri.parse(
                        'https://wa.me/${ProConfig.supportWhatsAppNumber}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                  ),
                  const Divider(height: 1, color: ProTheme.borderHairline),
                  ListTile(
                    leading: const Icon(
                      Icons.logout_rounded,
                      color: ProTheme.crimson,
                    ),
                    title: const Text(
                      'Sign out',
                      style: TextStyle(
                        color: ProTheme.crimson,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    onTap: () async {
                      await ProSupabaseService.instance.signOut();
                      widget.onSignedOut();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
