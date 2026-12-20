import 'dart:async';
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

  Future<void> _grantPermissions() async {
    setState(() => _requesting = true);
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        await Geolocator.requestPermission();
      }
    } catch (_) {}
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        sound: true,
        criticalAlert: true,
      );
    } catch (_) {}
    await widget.onContinue();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ProTheme.cardSurface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Access to features',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: ProTheme.brandInk,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Now we'll request access to features UstadPlace Pro needs so you can receive alerts and complete repair jobs.",
                style: TextStyle(
                  fontSize: 15,
                  color: ProTheme.inkMuted,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              const _PermissionRow(
                icon: Icons.near_me_rounded,
                title: 'Location',
                subtitle: 'For nearby customer jobs and navigation while Online',
              ),
              const Divider(height: 28, color: ProTheme.borderHairline),
              const _PermissionRow(
                icon: Icons.phone_android_rounded,
                title: 'Phone & Account',
                subtitle: 'To link your verified technician account and call customers',
              ),
              const Divider(height: 28, color: ProTheme.borderHairline),
              const _PermissionRow(
                icon: Icons.notifications_active_rounded,
                title: 'UstadPlace Pro notifications',
                subtitle: 'Instant alerts when nearby repair requests arrive',
              ),
              const Divider(height: 28, color: ProTheme.borderHairline),
              const _PermissionRow(
                icon: Icons.camera_alt_rounded,
                title: 'Camera & Photo Check',
                subtitle: 'For quick CNIC & selfie badge verification',
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ProTheme.brandInk,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _requesting ? null : _grantPermissions,
                  child: Text(
                    _requesting ? 'Configuring permissions...' : 'Continue',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _PermissionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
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
                  color: ProTheme.brandInk,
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
            ],
          ),
        ),
      ],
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
  String _selectedTrade = ProConfig.trades.first.id;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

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
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ProSupabaseService.instance.sendPhoneOtp(
      _phoneCtrl.text,
      name: _isSignUp ? _nameCtrl.text : null,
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
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ProSupabaseService.instance.verifyPhoneOtp(
      rawPhone: _phoneCtrl.text,
      token: _otpCtrl.text,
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
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.length < 6) {
      setState(() => _error = 'Enter a valid email and password (min 6 characters).');
      return;
    }
    if (_isSignUp && _nameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Enter your full name to create a technician account.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = _isSignUp
        ? await ProSupabaseService.instance.signUpWithEmailPassword(
            email: _emailCtrl.text,
            password: _passCtrl.text,
            fullName: _nameCtrl.text,
            phone: _phoneCtrl.text,
            trade: _selectedTrade,
          )
        : await ProSupabaseService.instance.signInWithEmailPassword(
            email: _emailCtrl.text,
            password: _passCtrl.text,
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
      backgroundColor: ProTheme.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: ProTheme.brandInk,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(
                      Icons.handyman_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'USTADPLACE PRO',
                    style: TextStyle(
                      color: ProTheme.brandInk,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: ProTheme.cardDecoration(),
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
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: ProTheme.brandInk,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          ProSupabaseService.pendingKycNotice,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: ProTheme.inkMuted,
                          ),
                        ),
                        if (_isSignUp && !_otpStep) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: ProTheme.canvas,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: ProTheme.borderHairline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Start earning in 3 steps',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: ProTheme.brandInk,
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
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            color: ProTheme.brandInk,
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: item.$2 == 'Step 1'
                                                ? ProTheme.onlineSoftBg
                                                : ProTheme.mutedSurface,
                                            borderRadius: BorderRadius.circular(
                                                ProTheme.pillRadius),
                                          ),
                                          child: Text(
                                            item.$2,
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w800,
                                              color: item.$2 == 'Step 1'
                                                  ? ProTheme.emeraldDark
                                                  : ProTheme.inkMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                const SizedBox(height: 6),
                                const Text(
                                  'You can browse jobs now. Going online unlocks after review — usually within 2 hours.',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: ProTheme.inkMuted,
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

                        // Full-width segmented toggle matching Customer App
                        if (!_otpStep) ...[
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: ProTheme.mutedSurface,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() {
                                      _useEmailMode = false;
                                      _error = null;
                                    }),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: !_useEmailMode
                                            ? ProTheme.cardSurface
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: !_useEmailMode
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x140F172A),
                                                  blurRadius: 6,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        'Phone (+92)',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: !_useEmailMode
                                              ? ProTheme.brandInk
                                              : ProTheme.inkMuted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => setState(() {
                                      _useEmailMode = true;
                                      _otpStep = false;
                                      _error = null;
                                    }),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 160),
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 10,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _useEmailMode
                                            ? ProTheme.cardSurface
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: _useEmailMode
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x140F172A),
                                                  blurRadius: 6,
                                                ),
                                              ]
                                            : null,
                                      ),
                                      child: Text(
                                        'Email & Password',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: _useEmailMode
                                              ? ProTheme.brandInk
                                              : ProTheme.inkMuted,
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
                              color: ProTheme.crimsonSoftBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0xFFFCA5A5),
                              ),
                            ),
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                color: ProTheme.crimson,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],

                        if (!_useEmailMode && !_otpStep) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: ProTheme.canvas,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: ProTheme.borderHairline,
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: ProTheme.cardSurface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: ProTheme.borderHairline,
                                    ),
                                  ),
                                  child: const Text(
                                    '🇵🇰 +92',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      fontFeatures: ProTheme.tabular,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _phoneCtrl,
                                    keyboardType: TextInputType.phone,
                                    decoration: const InputDecoration(
                                      hintText: '3XX XXXXXXX',
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      isDense: true,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_isSignUp) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _nameCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Full Name *',
                                hintText: 'e.g. Ansar Ahmed',
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedTrade,
                              decoration: const InputDecoration(
                                labelText: 'Trade Category *',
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
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ProTheme.brandInk,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _sendOtp,
                              child: Text(
                                _busy
                                    ? 'Sending code...'
                                    : (_isSignUp
                                        ? 'Send Verification Code'
                                        : 'Send Login Code'),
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
                            style: const TextStyle(
                              fontSize: 13,
                              color: ProTheme.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _otpCtrl,
                            keyboardType: TextInputType.number,
                            maxLength: 6,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 10,
                              fontFeatures: ProTheme.tabular,
                            ),
                            decoration: const InputDecoration(
                              hintText: '••••••',
                            ),
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ProTheme.brandInk,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _verifyOtp,
                              child: Text(
                                _busy
                                    ? 'Verifying...'
                                    : 'Verify & Open Pro Dashboard',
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
                                onPressed: () =>
                                    setState(() => _otpStep = false),
                                child: const Text('Change number'),
                              ),
                              TextButton(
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
                              decoration: const InputDecoration(
                                labelText: 'Full Name *',
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _phoneCtrl,
                              keyboardType: TextInputType.phone,
                              decoration: const InputDecoration(
                                labelText: 'Phone Number (03XX-XXXXXXX) *',
                              ),
                            ),
                            const SizedBox(height: 10),
                            DropdownButtonFormField<String>(
                              initialValue: _selectedTrade,
                              decoration: const InputDecoration(
                                labelText: 'Trade Category *',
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
                            decoration: const InputDecoration(
                              labelText: 'Email Address',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'Password (min 6 characters)',
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: ProTheme.brandInk,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _submitEmail,
                              child: Text(
                                _busy
                                    ? 'Please wait...'
                                    : (_isSignUp
                                        ? 'Create Technician Account'
                                        : 'Sign In'),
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
