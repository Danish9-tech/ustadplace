import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/supabase_service.dart';
import '../theme/ustad_theme.dart';

class CustomerYangoIntroGate extends StatefulWidget {
  final Widget child;
  const CustomerYangoIntroGate({super.key, required this.child});

  @override
  State<CustomerYangoIntroGate> createState() => _CustomerYangoIntroGateState();
}

class _CustomerYangoIntroGateState extends State<CustomerYangoIntroGate> {
  // 0 = Unified Brand Splash, 1 = "Just a moment" transition, 2 = Ready
  int _phase = 0;

  @override
  void initState() {
    super.initState();
    final isTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (isTest) {
      _phase = 2;
      return;
    }
    Future.delayed(const Duration(milliseconds: 950), () {
      if (!mounted) return;
      setState(() => _phase = 1);
      Future.delayed(const Duration(milliseconds: 900), () {
        if (!mounted) return;
        setState(() => _phase = 2);
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == 2) return widget.child;

    if (_phase == 0) {
      return Scaffold(
        backgroundColor: UstadTheme.brandInk,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: UstadTheme.brandTeal.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: UstadTheme.brandTeal.withValues(alpha: 0.8),
                    width: 2,
                  ),
                ),
                child: const Icon(
                  Icons.handyman_rounded,
                  color: Colors.white,
                  size: 40,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'USTADPLACE',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(UstadTheme.pillRadius),
                ),
                child: const Text(
                  'HOME SERVICES · KARACHI',
                  style: TextStyle(
                    color: Color(0xFF99F6E4),
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
              ),
            ],
          )
              .animate()
              .fadeIn(duration: 320.ms)
              .scaleXY(begin: 0.92, end: 1.0, duration: 360.ms),
        ),
      );
    }

    return Scaffold(
      backgroundColor: UstadTheme.surfaceBg,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Just a moment',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: UstadTheme.brandInk,
                  letterSpacing: -0.6,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Finding verified technicians nearby...',
                style: TextStyle(
                  fontSize: 14,
                  color: UstadTheme.slateMuted,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 148,
                child: Column(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: UstadTheme.brandTeal.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: UstadTheme.brandTeal,
                        size: 24,
                      ),
                    )
                        .animate(onPlay: (c) => c.repeat(reverse: true))
                        .slideX(begin: -0.18, end: 0.18, duration: 750.ms),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: const LinearProgressIndicator(
                        minHeight: 3,
                        color: UstadTheme.brandTeal,
                        backgroundColor: UstadTheme.borderHairline,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CustomerAuthScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;
  const CustomerAuthScreen({super.key, required this.onAuthenticated});

  @override
  State<CustomerAuthScreen> createState() => _CustomerAuthScreenState();
}

class _CustomerAuthScreenState extends State<CustomerAuthScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  bool _useEmailMode = false;
  bool _isEmailSignUp = true;
  bool _otpSent = false;
  bool _busy = false;
  String? _statusMsg;
  bool _isError = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    setState(() {
      _busy = true;
      _statusMsg = null;
      _isError = false;
    });
    final res = await CustomerSupabaseService.instance.sendPhoneOtp(
      rawPhone: _phoneCtrl.text.trim(),
      fullName: _nameCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res.ok) {
        _otpSent = true;
        _statusMsg = '6-digit SMS code sent. Enter it below to continue.';
      } else {
        _isError = true;
        _statusMsg = res.error ?? 'Could not send OTP.';
      }
    });
  }

  Future<void> _verifyOtp() async {
    setState(() {
      _busy = true;
      _statusMsg = null;
      _isError = false;
    });
    final res = await CustomerSupabaseService.instance.verifyPhoneOtp(
      rawPhone: _phoneCtrl.text.trim(),
      token: _otpCtrl.text.trim(),
      fullName: _nameCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) {
      widget.onAuthenticated();
    } else {
      setState(() {
        _isError = true;
        _statusMsg = res.error ?? 'Invalid verification code.';
      });
    }
  }

  Future<void> _submitEmailAuth() async {
    if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.length < 6) {
      setState(() {
        _isError = true;
        _statusMsg = 'Enter a valid email and password (min 6 characters).';
      });
      return;
    }
    if (_isEmailSignUp && _nameCtrl.text.trim().isEmpty) {
      setState(() {
        _isError = true;
        _statusMsg = 'Enter your full name to create a customer account.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _statusMsg = null;
      _isError = false;
    });

    final res = _isEmailSignUp
        ? await CustomerSupabaseService.instance.signUpWithEmailPassword(
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            fullName: _nameCtrl.text.trim(),
            phone: _phoneCtrl.text.trim(),
          )
        : await CustomerSupabaseService.instance.signInWithEmailPassword(
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
          );

    if (!mounted) return;
    setState(() => _busy = false);

    if (res.ok) {
      if (_isEmailSignUp &&
          !CustomerSupabaseService.instance.hasActiveSession) {
        setState(() {
          _isError = false;
          _isEmailSignUp = false;
          _statusMsg =
              'Account created! Check your email to confirm, then Sign In.';
        });
      } else {
        widget.onAuthenticated();
      }
    } else {
      setState(() {
        _isError = true;
        _statusMsg = res.error ?? 'Authentication failed.';
      });
    }
  }

  void _showLegalModal(String title, String body) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
        content: Text(body, style: const TextStyle(height: 1.45)),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: UstadTheme.brandInk),
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: UstadTheme.surfaceBg,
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
                      color: UstadTheme.brandInk,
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
                    'USTADPLACE',
                    style: TextStyle(
                      color: UstadTheme.brandInk,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: UstadTheme.cardDecoration(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _useEmailMode
                              ? (_isEmailSignUp
                                  ? 'CREATE CUSTOMER ACCOUNT'
                                  : 'SIGN IN WITH EMAIL')
                              : 'ENTER YOUR PHONE NUMBER',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: UstadTheme.brandInk,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _useEmailMode
                              ? 'Book verified electricians, plumbers & AC techs nearby.'
                              : 'We will send a confirmation code to your Pakistani mobile number.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 13,
                            color: UstadTheme.slateMuted,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // Full-width segmented switcher
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    _useEmailMode = false;
                                    _statusMsg = null;
                                  }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: !_useEmailMode
                                          ? UstadTheme.surfaceCard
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
                                            ? UstadTheme.brandInk
                                            : UstadTheme.slateMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() {
                                    _useEmailMode = true;
                                    _otpSent = false;
                                    _statusMsg = null;
                                  }),
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 160),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _useEmailMode
                                          ? UstadTheme.surfaceCard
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
                                            ? UstadTheme.brandInk
                                            : UstadTheme.slateMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        if (!_useEmailMode) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: UstadTheme.surfaceBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: UstadTheme.borderHairline,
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
                                    color: UstadTheme.surfaceCard,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: UstadTheme.borderHairline,
                                    ),
                                  ),
                                  child: const Text(
                                    '🇵🇰 +92',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      fontFeatures: UstadTheme.tabular,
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
                          const SizedBox(height: 12),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Full Name (for new customers)',
                              hintText: 'e.g. Bilal Raza',
                            ),
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: '6-Digit SMS Code',
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          SizedBox(
                            height: 52,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: UstadTheme.brandInk,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy
                                  ? null
                                  : (_otpSent ? _verifyOtp : _sendOtp),
                              child: Text(
                                _busy
                                    ? 'Please wait...'
                                    : (_otpSent
                                        ? 'Verify Code & Continue'
                                        : 'Continue with Phone'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ] else ...[
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('New Customer (Sign Up)'),
                                selected: _isEmailSignUp,
                                onSelected: (_) => setState(() {
                                  _isEmailSignUp = true;
                                  _statusMsg = null;
                                }),
                              ),
                              ChoiceChip(
                                label: const Text('Existing (Sign In)'),
                                selected: !_isEmailSignUp,
                                onSelected: (_) => setState(() {
                                  _isEmailSignUp = false;
                                  _statusMsg = null;
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_isEmailSignUp) ...[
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
                                labelText: 'Mobile Number (03XX-XXXXXXX, optional)',
                              ),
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
                          const SizedBox(height: 10),
                          TextField(
                            controller: _passwordCtrl,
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
                                backgroundColor: UstadTheme.brandInk,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _submitEmailAuth,
                              child: Text(
                                _busy
                                    ? 'Signing in...'
                                    : (_isEmailSignUp
                                        ? 'Create Customer Account'
                                        : 'Sign In'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ],

                        if (_statusMsg != null) ...[
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _isError
                                  ? UstadTheme.crimsonSoftBg
                                  : UstadTheme.onlineSoftBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _isError
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFF6EE7B7),
                              ),
                            ),
                            child: Text(
                              _statusMsg!,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _isError
                                    ? UstadTheme.crimson
                                    : UstadTheme.emeraldDark,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      const Text(
                        'By continuing, I accept the ',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: UstadTheme.slateMuted,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showLegalModal(
                          'User Agreement',
                          'UstadPlace connects homeowners directly with verified local technicians at 0% platform commission.',
                        ),
                        child: const Text(
                          'User Agreement',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: UstadTheme.brandTeal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Text(
                        ' and ',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: UstadTheme.slateMuted,
                        ),
                      ),
                      GestureDetector(
                        onTap: () => _showLegalModal(
                          'Privacy Policy',
                          'Your location and contact number are shared only with the technician whose quotation you confirm.',
                        ),
                        child: const Text(
                          'Privacy Policy.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: UstadTheme.brandTeal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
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
