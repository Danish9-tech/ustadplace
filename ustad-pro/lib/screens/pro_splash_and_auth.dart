import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
    await Future<void>.delayed(const Duration(milliseconds: 1400));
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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              ProTheme.emeraldDark,
              Color(0xFF065F46),
              ProTheme.obsidian,
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ProTheme.emerald.withValues(alpha: 0.8),
                    width: 2.5,
                  ),
                ),
                child: const Icon(
                  Icons.handyman_rounded,
                  color: Colors.white,
                  size: 42,
                ),
              )
                  .animate()
                  .scale(
                    begin: const Offset(0.75, 0.75),
                    end: const Offset(1.0, 1.0),
                    duration: 550.ms,
                    curve: Curves.easeOutBack,
                  )
                  .then()
                  .shimmer(duration: 900.ms),
              const SizedBox(height: 22),
              const Text(
                'USTADPLACE PRO',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontStyle: FontStyle.italic,
                ),
              ).animate().fadeIn(duration: 450.ms).slideY(begin: 0.25, end: 0),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  '0% COMMISSION · KEEP 100% CASH',
                  style: TextStyle(
                    color: Color(0xFFA7F3D0),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ).animate().fadeIn(delay: 250.ms),
            ],
          ),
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
      backgroundColor: Colors.white,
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
                  color: ProTheme.inkPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Now we'll request access to features UstadPlace Pro needs so you can receive alerts and complete repair jobs.",
                style: TextStyle(
                  fontSize: 15,
                  color: Color(0xFF4B5563),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 28),
              const _PermissionRow(
                icon: Icons.near_me_rounded,
                title: 'Location',
                subtitle: 'For live customer radar & turn-by-turn navigation while on duty',
              ),
              const Divider(height: 28, color: Color(0xFFE5E7EB)),
              const _PermissionRow(
                icon: Icons.phone_android_rounded,
                title: 'Phone & Account',
                subtitle: 'To link your verified technician account and call customers',
              ),
              const Divider(height: 28, color: Color(0xFFE5E7EB)),
              const _PermissionRow(
                icon: Icons.notifications_active_rounded,
                title: 'UstadPlace Pro notifications',
                subtitle: '10-second lock-screen ring alerts when nearby repairs arrive',
              ),
              const Divider(height: 28, color: Color(0xFFE5E7EB)),
              const _PermissionRow(
                icon: Icons.camera_alt_rounded,
                title: 'Camera & Photo Check',
                subtitle: 'For quick CNIC & selfie badge verification',
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: ProTheme.emerald,
                    foregroundColor: ProTheme.obsidian,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  onPressed: _requesting ? null : _grantPermissions,
                  child: Text(
                    _requesting ? 'Configuring permissions...' : 'Next',
                    style: const TextStyle(
                      fontSize: 16,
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
            color: ProTheme.emerald.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: ProTheme.emeraldDark, size: 22),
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
                  color: ProTheme.inkPrimary,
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
  bool _isSignUp = false;
  bool _otpStep = false;
  bool _busy = false;
  int _resendSec = 0;
  Timer? _resendTimer;
  String? _error;

  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _otpCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  @override
  void dispose() {
    _resendTimer?.cancel();
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _nameCtrl.dispose();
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
      name: _nameCtrl.text,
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
      name: _nameCtrl.text,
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
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = _isSignUp
        ? await ProSupabaseService.instance.signUpWithEmailPassword(
            email: _emailCtrl.text,
            password: _passCtrl.text,
            fullName: _nameCtrl.text.isEmpty ? 'Karachi Technician' : _nameCtrl.text,
            phone: _phoneCtrl.text,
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
    final supabaseReady = ProSupabaseService.instance.isSupabaseConfigured;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  if (_otpStep)
                    IconButton(
                      onPressed: () => setState(() => _otpStep = false),
                      icon: const Icon(Icons.arrow_back_rounded),
                    )
                  else
                    const SizedBox(width: 40),
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(value: false, label: Text('Phone')),
                      ButtonSegment(value: true, label: Text('Email')),
                    ],
                    selected: {_useEmailMode},
                    onSelectionChanged: (s) => setState(() {
                      _useEmailMode = s.first;
                      _otpStep = false;
                      _error = null;
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: ProTheme.emerald.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        'USTADPLACE\nPRO',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: ProTheme.emeraldDark,
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          fontStyle: FontStyle.italic,
                          height: 1.05,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _otpStep
                          ? 'Enter 6-digit SMS code'
                          : _useEmailMode
                              ? (_isSignUp
                                  ? 'Create Technician Partner Account'
                                  : 'Technician Partner Sign In')
                              : 'Log in with your phone number',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: ProTheme.inkPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              if (!supabaseReady)
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: ProTheme.amber.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: ProTheme.amber.withValues(alpha: 0.5),
                    ),
                  ),
                  child: const Text(
                    'Preview Build Notice: Add SUPABASE_ANON_KEY in GitHub Secrets for live OTP & database sync — or tap "Explore Live Demo Sandbox" below to test every screen and job flow right now.',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),

              if (_error != null) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ProTheme.crimson.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: ProTheme.crimson,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],

              if (!_useEmailMode && !_otpStep) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: ProTheme.canvas,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '🇵🇰  Pakistan',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '+92',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: ProTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Mobile Number',
                    hintText: '0336 2377416',
                    prefixText: '+92 ',
                    filled: true,
                    fillColor: ProTheme.canvas,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Full Name (for new partners)',
                    hintText: 'e.g. Ansar Ahmed',
                    filled: true,
                    fillColor: ProTheme.canvas,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ProTheme.emerald,
                      foregroundColor: ProTheme.obsidian,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _busy ? null : _sendOtp,
                    child: Text(
                      _busy ? 'Sending code...' : 'Sign in or sign up',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ] else if (!_useEmailMode && _otpStep) ...[
                Text(
                  'We sent an SMS verification code to ${_phoneCtrl.text}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: ProTheme.inkMuted),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _otpCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 10,
                  ),
                  decoration: InputDecoration(
                    hintText: '••••••',
                    filled: true,
                    fillColor: ProTheme.canvas,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ProTheme.obsidian,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _busy ? null : _verifyOtp,
                    child: Text(
                      _busy ? 'Verifying...' : 'Verify & Open Pro Dashboard',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _resendSec > 0 ? null : _sendOtp,
                  child: Text(
                    _resendSec > 0
                        ? 'Resend SMS code in $_resendSec s'
                        : 'Resend SMS code',
                  ),
                ),
              ] else ...[
                if (_isSignUp) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Full Name',
                      filled: true,
                      fillColor: ProTheme.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Pakistani Mobile (+92...)',
                      filled: true,
                      fillColor: ProTheme.canvas,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address',
                    filled: true,
                    fillColor: ProTheme.canvas,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    filled: true,
                    fillColor: ProTheme.canvas,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 54,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: ProTheme.emeraldDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    onPressed: _busy ? null : _submitEmail,
                    child: Text(
                      _busy
                          ? 'Please wait...'
                          : (_isSignUp ? 'Create Pro Account' : 'Sign In'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _isSignUp = !_isSignUp),
                  child: Text(
                    _isSignUp
                        ? 'Already registered? Sign In'
                        : 'New technician? Create Email Account',
                  ),
                ),
              ],

              const SizedBox(height: 22),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'OR TEST INSTANTLY',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: ProTheme.inkMuted,
                      ),
                    ),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  side: const BorderSide(color: ProTheme.emeraldDark, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: () {
                  ProSupabaseService.instance.enterDemoMode(
                    name: _nameCtrl.text,
                    phone: _phoneCtrl.text,
                  );
                  widget.onAuthenticated();
                },
                icon: const Icon(
                  Icons.bolt_rounded,
                  color: ProTheme.emeraldDark,
                ),
                label: const Text(
                  'Explore Live Demo Sandbox',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ProTheme.emeraldDark,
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
