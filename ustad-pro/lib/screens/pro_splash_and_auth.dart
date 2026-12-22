import 'dart:async';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/pro_config.dart';
import '../services/pro_supabase_service.dart';
import '../theme/pro_theme.dart';

class ProEntryGate extends StatefulWidget {
  final Widget Function(VoidCallback onSignedOut) authenticatedBuilder;
  const ProEntryGate({super.key, required this.authenticatedBuilder});

  @override
  State<ProEntryGate> createState() => _ProEntryGateState();
}

class _ProEntryGateState extends State<ProEntryGate> {
  bool _splashDone = false;
  bool _permissionsSeen = true;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getBool('pro_permissions_seen_v2') ?? false;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (!mounted) return;
    setState(() {
      _permissionsSeen = seen;
      _splashDone = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_splashDone) {
      return const _ProSplashScreen();
    }

    if (!_permissionsSeen) {
      return _ProPermissionsScreen(
        onContinue: () async {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool('pro_permissions_seen_v2', true);
          if (mounted) setState(() => _permissionsSeen = true);
        },
      );
    }

    return AnimatedBuilder(
      animation: ProSupabaseService.instance,
      builder: (context, _) {
        if (ProSupabaseService.instance.hasActiveSession) {
          return widget.authenticatedBuilder(() => setState(() {}));
        }
        return ProAuthScreen(
          onAuthenticated: () => setState(() {}),
        );
      },
    );
  }
}

class _ProSplashScreen extends StatelessWidget {
  const _ProSplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ProTheme.brandInk,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: ProTheme.brandTeal.withValues(alpha: 0.16),
                shape: BoxShape.circle,
                border: Border.all(
                  color: ProTheme.brandTeal.withValues(alpha: 0.8),
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.handyman_rounded,
                color: Colors.white,
                size: 40,
              ),
            )
                .animate()
                .fadeIn(duration: 320.ms)
                .scaleXY(begin: 0.92, end: 1.0, duration: 360.ms),
            const SizedBox(height: 20),
            const Text(
              'USTADPLACE PRO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 30,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ).animate().fadeIn(duration: 420.ms),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(ProTheme.pillRadius),
              ),
              child: const Text(
                'TECHNICIAN PARTNER APP',
                style: TextStyle(
                  color: Color(0xFF99F6E4),
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
            ).animate().fadeIn(delay: 220.ms),
          ],
        ),
      ),
    );
  }
}

class _ProPermissionsScreen extends StatefulWidget {
  final Future<void> Function() onContinue;
  const _ProPermissionsScreen({required this.onContinue});

  @override
  State<_ProPermissionsScreen> createState() => _ProPermissionsScreenState();
}

class _ProPermissionsScreenState extends State<_ProPermissionsScreen> {
  bool _requesting = false;
  String? _locationStatus;
  String? _notifStatus;

  Future<void> _requestLocation() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      final granted = perm == LocationPermission.whileInUse ||
          perm == LocationPermission.always;
      setState(() => _locationStatus = granted ? 'Allowed' : 'Denied');
    } catch (_) {
      if (!mounted) return;
      setState(() => _locationStatus = 'Unavailable');
    }
  }

  Future<void> _requestNotifications() async {
    try {
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        sound: true,
        criticalAlert: true,
      );
      if (!mounted) return;
      final granted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
      setState(() => _notifStatus = granted ? 'Allowed' : 'Denied');
    } catch (_) {
      if (!mounted) return;
      setState(() =>
          _notifStatus = 'Push alerts not active in this build (in-app updates still work)');
    }
  }

  Future<void> _grantPermissions() async {
    setState(() => _requesting = true);
    if (_locationStatus == null) {
      await _requestLocation();
    }
    if (_notifStatus == null) {
      await _requestNotifications();
    }
    await widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Scrollbar(
                thumbVisibility: true,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Access to features',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: Theme.of(context).colorScheme.onSurface,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Now we'll request access to features UstadPlace Pro needs so you can receive alerts and complete repair jobs.",
                      style: TextStyle(
                        fontSize: 15,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    _PermissionRow(
                      icon: Icons.near_me_rounded,
                      title: 'Location',
                      subtitle:
                          'For nearby customer jobs and navigation while Online',
                      statusLabel: _locationStatus,
                      onTap: _requesting ? null : _requestLocation,
                    ),
                    const Divider(height: 24, color: ProTheme.borderHairline),
                    const _PermissionRow(
                      icon: Icons.phone_android_rounded,
                      title: 'Phone & Account',
                      subtitle:
                          'To link your verified technician account and call customers. Used when you sign up or verify your account.',
                    ),
                    const Divider(height: 24, color: ProTheme.borderHairline),
                    _PermissionRow(
                      icon: Icons.notifications_active_rounded,
                      title: 'UstadPlace Pro notifications',
                      subtitle:
                          'Instant alerts when nearby repair requests arrive',
                      statusLabel: _notifStatus,
                      onTap: _requesting ? null : _requestNotifications,
                    ),
                    const Divider(height: 24, color: ProTheme.borderHairline),
                    const _PermissionRow(
                      icon: Icons.camera_alt_rounded,
                      title: 'Camera & Photo Check',
                      subtitle: 'For quick CNIC & selfie badge verification',
                    ),
                  ],
                ),
              ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
              decoration: const BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                border: Border(
                  top: BorderSide(color: ProTheme.borderHairline),
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ProTheme.brandInk,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: _requesting ? null : _grantPermissions,
                    child: Text(
                      _requesting ? 'Configuring...' : 'Continue',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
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

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String? statusLabel;
  final VoidCallback? onTap;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.statusLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: ProTheme.brandTeal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: ProTheme.brandTeal, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: ProTheme.inkMuted,
                    height: 1.35,
                  ),
                ),
                if (statusLabel != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: statusLabel == 'Allowed'
                          ? ProTheme.onlineSoftBg
                          : ProTheme.mutedSurface,
                      borderRadius: BorderRadius.circular(ProTheme.pillRadius),
                    ),
                    child: Text(
                      statusLabel!,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: statusLabel == 'Allowed'
                            ? ProTheme.emeraldDark
                            : ProTheme.inkMuted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return rowContent;
    return Semantics(
      button: true,
      label: statusLabel != null ? '$title, $statusLabel' : 'Request $title',
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: rowContent,
        ),
      ),
    );
  }
}

class ProAuthScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;
  const ProAuthScreen({super.key, required this.onAuthenticated});

  @override
  State<ProAuthScreen> createState() => _ProAuthScreenState();
}

class _ProAuthScreenState extends State<ProAuthScreen> {
  bool _useEmailMode = false;
  bool _isSignUp = true;
  bool _otpStep = false;
  bool _busy = false;
  int _resendSec = 0;
  Timer? _resendTimer;
  String? _error;
  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _otpError;
  String _selectedTrade = ProConfig.trades.first.id;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  void _clearErrors() {
    _error = null;
    _nameError = null;
    _phoneError = null;
    _emailError = null;
    _passwordError = null;
    _otpError = null;
  }

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  void _startCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendSec = 30);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSec <= 1) {
        t.cancel();
        setState(() => _resendSec = 0);
      } else {
        setState(() => _resendSec -= 1);
      }
    });
  }

  Future<void> _sendOtp() async {
    final rawPhone = _phoneCtrl.text.trim();
    final name = _nameCtrl.text.trim();
    String? phoneErr;
    String? nameErr;
    if (rawPhone.isEmpty || ProSupabaseService.toE164Pakistan(rawPhone) == null) {
      phoneErr = 'Enter a valid number (e.g. 0300-1234567).';
    }
    if (_isSignUp && name.isEmpty) {
      nameErr = 'Enter your full name.';
    }
    if (phoneErr != null || nameErr != null) {
      setState(() {
        _error = null;
        _phoneError = phoneErr;
        _nameError = nameErr;
      });
      return;
    }
    setState(() {
      _busy = true;
      _clearErrors();
    });
    final res = await ProSupabaseService.instance.sendPhoneOtp(
      rawPhone,
      name: _isSignUp ? name : null,
      trade: _isSignUp ? _selectedTrade : null,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!res.ok) {
      setState(() => _error = res.error);
      return;
    }
    _startCooldown();
    setState(() => _otpStep = true);
  }

  Future<void> _verifyOtp() async {
    final token = _otpCtrl.text.trim();
    if (token.length < 6) {
      setState(() {
        _error = null;
        _otpError = 'Enter the 6-digit SMS code.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _clearErrors();
    });
    final res = await ProSupabaseService.instance.verifyPhoneOtp(
      rawPhone: _phoneCtrl.text,
      token: token,
      name: _isSignUp ? _nameCtrl.text : null,
      trade: _isSignUp ? _selectedTrade : null,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!res.ok) {
      setState(() => _error = res.error);
      return;
    }
    widget.onAuthenticated();
  }

  Future<void> _submitEmail() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    String? nameErr;
    String? phoneErr;
    String? emailErr;
    String? passErr;
    if (_isSignUp && name.isEmpty) {
      nameErr = 'Enter your full name.';
    }
    if (_isSignUp &&
        (phone.isEmpty || ProSupabaseService.toE164Pakistan(phone) == null)) {
      phoneErr = 'Enter a valid number (03XX-XXXXXXX).';
    }
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      emailErr = 'Enter a valid email address.';
    }
    if (pass.length < 6) {
      passErr = 'Password must be at least 6 characters.';
    }
    if (nameErr != null ||
        phoneErr != null ||
        emailErr != null ||
        passErr != null) {
      setState(() {
        _error = null;
        _nameError = nameErr;
        _phoneError = phoneErr;
        _emailError = emailErr;
        _passwordError = passErr;
      });
      return;
    }
    setState(() {
      _busy = true;
      _clearErrors();
    });
    final res = _isSignUp
        ? await ProSupabaseService.instance.signUpWithEmailPassword(
            email: email,
            password: pass,
            fullName: name,
            phone: phone,
            trade: _selectedTrade,
          )
        : await ProSupabaseService.instance.signInWithEmailPassword(
            email: email,
            password: pass,
          );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!res.ok) {
      setState(() => _error = res.error);
      return;
    }
    widget.onAuthenticated();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.handyman_rounded,
                      color: Theme.of(context).colorScheme.onPrimary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'USTADPLACE PRO',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: Theme.of(context).dividerColor,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _otpStep
                              ? 'Enter 6-digit SMS code'
                              : _isSignUp
                                  ? 'CREATE TECHNICIAN ACCOUNT'
                                  : 'TECHNICIAN SIGN IN',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: Theme.of(context).colorScheme.onSurface,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          ProSupabaseService.pendingKycNotice,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (_isSignUp && !_otpStep) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Theme.of(context).dividerColor,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start earning in 4 steps',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: Theme.of(context).colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                for (final item in const [
                                  ('Phone number verified', 'Step 1'),
                                  ('CNIC front photo', 'Upload'),
                                  ('CNIC back photo', 'Upload'),
                                  ('Selfie with CNIC', 'Upload'),
                                ])
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          item.$1,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: Theme.of(context).colorScheme.onSurface,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: item.$2 == 'Step 1'
                                                ? Theme.of(context).colorScheme.primaryContainer
                                                : Theme.of(context).colorScheme.surfaceContainerHighest,
                                            borderRadius: BorderRadius.circular(ProTheme.pillRadius),
                                          ),
                                          child: Text(
                                            item.$2,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: item.$2 == 'Step 1'
                                                  ? Theme.of(context).colorScheme.onPrimaryContainer
                                                  : Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                Text(
                                  'You can browse jobs now. Going online unlocks after review — usually within 2 hours.',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        if (!_otpStep) ...[
                          Wrap(
                            alignment: WrapAlignment.center,
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('New Technician (Sign Up)'),
                                selected: _isSignUp,
                                onSelected: (_) => setState(() {
                                  _isSignUp = true;
                                  _error = null;
                                }),
                              ),
                              ChoiceChip(
                                label: const Text('Existing (Sign In)'),
                                selected: !_isSignUp,
                                onSelected: (_) => setState(() {
                                  _isSignUp = false;
                                  _error = null;
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                        ],

                        // Full-width segmented toggle (48dp min touch targets, balanced single line)
                        if (!_otpStep) ...[
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Semantics(
                                    button: true,
                                    excludeSemantics: true,
                                    selected: !_useEmailMode,
                                    label: _isSignUp ? 'Sign up with Phone' : 'Sign in with Phone',
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => setState(() {
                                        _useEmailMode = false;
                                        _clearErrors();
                                      }),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 160),
                                        constraints:
                                            const BoxConstraints(minHeight: 48),
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: !_useEmailMode
                                              ? Theme.of(context).cardColor
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          boxShadow: !_useEmailMode
                                              ? [
                                                  BoxShadow(
                                                    color: Theme.of(context).shadowColor.withValues(alpha: 0.1),
                                                    blurRadius: 6,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Phone',
                                            maxLines: 1,
                                            softWrap: false,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: !_useEmailMode
                                                  ? Theme.of(context).colorScheme.onSurface
                                                  : Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Semantics(
                                    button: true,
                                    excludeSemantics: true,
                                    selected: _useEmailMode,
                                    label: _isSignUp ? 'Sign up with Email' : 'Sign in with Email',
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: () => setState(() {
                                        _useEmailMode = true;
                                        _otpStep = false;
                                        _clearErrors();
                                      }),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 160),
                                        constraints:
                                            const BoxConstraints(minHeight: 48),
                                        alignment: Alignment.center,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 10,
                                        ),
                                        decoration: BoxDecoration(
                                          color: _useEmailMode
                                              ? Theme.of(context).cardColor
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          boxShadow: _useEmailMode
                                              ? [
                                                  BoxShadow(
                                                    color: Theme.of(context).shadowColor.withValues(alpha: 0.1),
                                                    blurRadius: 6,
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'Email',
                                            maxLines: 1,
                                            softWrap: false,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 13.5,
                                              color: _useEmailMode
                                                  ? Theme.of(context).colorScheme.onSurface
                                                  : Theme.of(context).colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],

                        if (_error != null) ...[
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _error!,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onErrorContainer,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (_isSignUp &&
                                    (_error!.toLowerCase().contains('already exists') ||
                                        _error!.toLowerCase().contains('try signing in'))) ...[
                                  const SizedBox(height: 4),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 4),
                                      minimumSize: const Size(48, 48),
                                      tapTargetSize:
                                          MaterialTapTargetSize.padded,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isSignUp = false;
                                        _error = null;
                                      });
                                    },
                                    child: Text(
                                      'Switch to Sign In \u2192',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],

                        if (!_useEmailMode && !_otpStep) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _phoneError != null
                                    ? Theme.of(context).colorScheme.error
                                    : Theme.of(context).dividerColor,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).cardColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: Theme.of(context).dividerColor,
                                    ),
                                  ),
                                  child: Text(
                                    '🇵🇰 +92',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      fontFeatures: ProTheme.tabular,
                                      color: Theme.of(context).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: TextField(
                                    controller: _phoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                      LengthLimitingTextInputFormatter(11),
                                    ],
                                    scrollPadding:
                                        const EdgeInsets.only(bottom: 120),
                                    onChanged: (_) {
                                      if (_phoneError != null) {
                                        setState(() => _phoneError = null);
                                      }
                                    },
                                    decoration: InputDecoration(
                                      labelText: 'Mobile',
                                      hintText: '0300-1234567',
                                      floatingLabelBehavior:
                                          FloatingLabelBehavior.never,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      isDense: false,
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 14,
                                      ),
                                      labelStyle: TextStyle(
                                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_phoneError != null) ...[
                            const SizedBox(height: 6),
                            Padding(
                              padding: const EdgeInsets.only(left: 12),
                              child: Text(
                                _phoneError!,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                          if (_isSignUp) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _nameCtrl,
                              onChanged: (_) {
                                if (_nameError != null) {
                                  setState(() => _nameError = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Full Name *',
                                hintText: 'e.g. Ansar Ahmed',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                                errorText: _nameError,
                                errorMaxLines: 2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedTrade,
                              decoration: const InputDecoration(
                                labelText: 'Trade Category *',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                              ),
                              items: ProConfig.trades
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t.id,
                                      child: Text(t.labelEn),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedTrade = v);
                                }
                              },
                            ),
                          ],
                          const SizedBox(height: 18),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _sendOtp,
                              child: Text(
                                _busy ? 'Sending code...' : 'Send Code',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ] else if (!_useEmailMode && _otpStep) ...[
                          Text(
                            'We sent an SMS verification code to ${_phoneCtrl.text}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _otpCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            onChanged: (_) {
                              if (_otpError != null) {
                                setState(() => _otpError = null);
                              }
                            },
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 10,
                              fontFeatures: ProTheme.tabular,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                            decoration: InputDecoration(
                              labelText: 'SMS Code',
                              hintText: '••••••',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              errorText: _otpError,
                              errorMaxLines: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _verifyOtp,
                              child: Text(
                                _busy ? 'Verifying...' : 'Verify Code',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: () =>
                                    setState(() => _otpStep = false),
                                child: const Text('Change number'),
                              ),
                              TextButton(
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: _resendSec > 0 ? null : _sendOtp,
                                child: Text(
                                  _resendSec > 0
                                      ? 'Resend in $_resendSec s'
                                      : 'Resend code',
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          if (_isSignUp) ...[
                            TextField(
                              controller: _nameCtrl,
                              onChanged: (_) {
                                if (_nameError != null) {
                                  setState(() => _nameError = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Full Name *',
                                hintText: 'e.g. Ansar Ahmed',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                                errorText: _nameError,
                                errorMaxLines: 2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                                LengthLimitingTextInputFormatter(11),
                              ],
                              scrollPadding:
                                  const EdgeInsets.only(bottom: 120),
                              onChanged: (_) {
                                if (_phoneError != null) {
                                  setState(() => _phoneError = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Phone Number *',
                                hintText: 'e.g. 0300-1234567',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                                errorText: _phoneError,
                                errorMaxLines: 2,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 14,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedTrade,
                              decoration: const InputDecoration(
                                labelText: 'Trade Category *',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                              ),
                              items: ProConfig.trades
                                  .map(
                                    (t) => DropdownMenuItem(
                                      value: t.id,
                                      child: Text(t.labelEn),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _selectedTrade = v);
                                }
                              },
                            ),
                            const SizedBox(height: 10),
                          ],
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            scrollPadding: const EdgeInsets.only(bottom: 120),
                            onChanged: (_) {
                              if (_emailError != null || _error != null) {
                                setState(() { _emailError = null; _error = null; });
                              }
                            },
                            decoration: InputDecoration(
                              labelText: _isSignUp ? 'Email Address *' : 'Email Address',
                              hintText: 'you@example.com',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              errorText: _emailError,
                              errorMaxLines: 2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: _obscurePassword,
                            scrollPadding: const EdgeInsets.only(bottom: 140),
                            onChanged: (_) {
                              if (_passwordError != null) {
                                setState(() => _passwordError = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: _isSignUp ? 'Password *' : 'Password',
                              hintText: 'Min 6 characters',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              errorText: _passwordError,
                              errorMaxLines: 2,
                              suffixIcon: IconButton(
                                tooltip: _obscurePassword
                                    ? 'Show password'
                                    : 'Hide password',
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: Theme.of(context).colorScheme.primary,
                                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _submitEmail,
                              child: Text(
                                _busy
                                    ? 'Please wait...'
                                    : (_isSignUp ? 'Create Account' : 'Sign In'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
