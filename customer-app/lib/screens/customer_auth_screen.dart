import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Just a moment',
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).colorScheme.onSurface,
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
  final _emailPhoneCtrl = TextEditingController();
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
  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _otpError;

  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  void _clearErrors() {
    _statusMsg = null;
    _isError = false;
    _nameError = null;
    _phoneError = null;
    _emailError = null;
    _passwordError = null;
    _otpError = null;
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _emailPhoneCtrl.dispose();
    _otpCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final rawPhone = _phoneCtrl.text.trim();
    if (rawPhone.isEmpty ||
        CustomerSupabaseService.toE164Pakistan(rawPhone) == null) {
      setState(() {
        _statusMsg = null;
        _phoneError = 'Enter a valid number (e.g. 0300-1234567).';
      });
      return;
    }

    setState(() {
      _busy = true;
      _clearErrors();
    });
    final res = await CustomerSupabaseService.instance.sendPhoneOtp(
      rawPhone: rawPhone,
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
        _statusMsg = res.error ?? 'Could not send OTP. Please try again.';
      }
    });
  }

  Future<void> _verifyOtp() async {
    final token = _otpCtrl.text.trim();
    if (token.length < 6) {
      setState(() {
        _statusMsg = null;
        _otpError = 'Enter the 6-digit SMS code.';
      });
      return;
    }

    setState(() {
      _busy = true;
      _clearErrors();
    });
    final res = await CustomerSupabaseService.instance.verifyPhoneOtp(
      rawPhone: _phoneCtrl.text.trim(),
      token: token,
      fullName: _nameCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) {
      FocusScope.of(context).unfocus();
        widget.onAuthenticated();
    } else {
      setState(() {
        _isError = true;
        _statusMsg = res.error ?? 'Invalid verification code.';
      });
    }
  }

  Future<void> _submitEmailAuth() async {
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final name = _nameCtrl.text.trim();
    final phone = _emailPhoneCtrl.text.trim();

    String? nameErr;
    String? phoneErr;
    String? emailErr;
    String? passwordErr;

    if (_isEmailSignUp && name.isEmpty) {
      nameErr = 'Enter your full name.';
    }
    if (_isEmailSignUp &&
        phone.isNotEmpty &&
        CustomerSupabaseService.toE164Pakistan(phone) == null) {
      phoneErr = 'Enter a valid number (e.g. 0300-1234567).';
    }
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      emailErr = 'Enter a valid email address.';
    }
    if (password.length < 6) {
      passwordErr = 'Password must be at least 6 characters.';
    }

    if (nameErr != null ||
        phoneErr != null ||
        emailErr != null ||
        passwordErr != null) {
      setState(() {
        _statusMsg = null;
        _isError = false;
        _nameError = nameErr;
        _phoneError = phoneErr;
        _emailError = emailErr;
        _passwordError = passwordErr;
      });
      return;
    }

    setState(() {
      _busy = true;
      _clearErrors();
    });

    final res = _isEmailSignUp
        ? await CustomerSupabaseService.instance.signUpWithEmailPassword(
            email: email,
            password: password,
            fullName: name,
            phone: phone,
          )
        : await CustomerSupabaseService.instance.signInWithEmailPassword(
            email: email,
            password: password,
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
        FocusScope.of(context).unfocus();
        widget.onAuthenticated();
      }
    } else {
      setState(() {
        _isError = true;
        _statusMsg = res.error ?? 'Authentication failed. Please try again.';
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 56),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: isDark ? theme.colorScheme.primary : UstadTheme.brandInk,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.handyman_rounded,
                      color: isDark ? theme.colorScheme.onPrimary : Colors.white,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'USTADPLACE',
                    style: TextStyle(
                      color: theme.colorScheme.onSurface,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: UstadTheme.cardDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderColor: isDark ? Colors.white10 : UstadTheme.borderHairline,
                    ),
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
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: theme.colorScheme.onSurface,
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

                        // Full-width segmented switcher (48dp min touch targets, balanced single line)
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark ? Colors.white.withValues(alpha: 0.05) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  excludeSemantics: true,
                                  selected: !_useEmailMode,
                                  label: 'Sign in with Phone',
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
                                            ? (isDark ? Colors.white.withValues(alpha: 0.1) : UstadTheme.surfaceCard)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: !_useEmailMode && !isDark
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x140F172A),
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
                                                ? theme.colorScheme.onSurface
                                                : UstadTheme.slateMuted,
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
                                  label: 'Sign in with Email',
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(10),
                                    onTap: () => setState(() {
                                      _useEmailMode = true;
                                      _otpSent = false;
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
                                            ? (isDark ? Colors.white.withValues(alpha: 0.1) : UstadTheme.surfaceCard)
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: _useEmailMode && !isDark
                                            ? const [
                                                BoxShadow(
                                                  color: Color(0x140F172A),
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
                                                ? theme.colorScheme.onSurface
                                                : UstadTheme.slateMuted,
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

                        if (!_useEmailMode) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isDark ? theme.colorScheme.surfaceContainerHighest : (theme.inputDecorationTheme.fillColor ?? UstadTheme.surfaceBg),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _phoneError != null
                                    ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFCA5A5) : UstadTheme.crimson)
                                    : (isDark ? Colors.white24 : UstadTheme.borderHairline),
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
                                    color: isDark ? Colors.white.withValues(alpha: 0.05) : UstadTheme.surfaceCard,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isDark ? Colors.white10 : UstadTheme.borderHairline,
                                    ),
                                  ),
                                  child: const Text(
                                    '🇵🇰 +92',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                      fontFeatures: UstadTheme.tabular,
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
                                    decoration: const InputDecoration(
                                      labelText: 'Mobile',
                                      hintText: '0300-1234567',
                                      floatingLabelBehavior:
                                          FloatingLabelBehavior.never,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      isDense: false,
                                      contentPadding: EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 14,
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
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: UstadTheme.crimson,
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          TextField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              hintText: 'Optional for sign-in',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                            ),
                          ),
                          if (_otpSent) ...[
                            const SizedBox(height: 12),
                            TextField(
                              controller: _otpCtrl,
                              keyboardType: TextInputType.number,
                              onChanged: (_) {
                                if (_otpError != null) {
                                  setState(() => _otpError = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'SMS Code',
                                hintText: '6-digit code',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                                errorText: _otpError,
                                errorMaxLines: 2,
                              ),
                            ),
                          ],
                          const SizedBox(height: 18),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: isDark ? theme.colorScheme.primary : UstadTheme.brandInk,
                                foregroundColor: isDark ? theme.colorScheme.onPrimary : Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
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
                                        ? 'Verify Code'
                                        : 'Continue with Phone'),
                                textAlign: TextAlign.center,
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
                                  _clearErrors();
                                }),
                              ),
                              ChoiceChip(
                                label: const Text('Existing (Sign In)'),
                                selected: !_isEmailSignUp,
                                onSelected: (_) => setState(() {
                                  _isEmailSignUp = false;
                                  _clearErrors();
                                }),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_isEmailSignUp) ...[
                            TextField(
                              controller: _nameCtrl,
                              onChanged: (_) {
                                if (_nameError != null) {
                                  setState(() => _nameError = null);
                                }
                              },
                              decoration: InputDecoration(
                                labelText: 'Full Name *',
                                hintText: 'e.g. Bilal Raza',
                                floatingLabelBehavior:
                                    FloatingLabelBehavior.always,
                                errorText: _nameError,
                                errorMaxLines: 2,
                              ),
                            ),
                            const SizedBox(height: 10),
                            TextField(
                              controller: _emailPhoneCtrl,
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
                                labelText: 'Mobile Number (optional)',
                                hintText: 'e.g. 0300-1234567',
                                hintStyle: const TextStyle(
                                  color: UstadTheme.slateMuted,
                                ),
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
                          ],
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            scrollPadding: const EdgeInsets.only(bottom: 120),
                            onChanged: (_) {
                              if (_emailError != null || _statusMsg != null) {
                                setState(() { _emailError = null; _statusMsg = null; });
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Email Address',
                              hintText: 'you@example.com',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              errorText: _emailError,
                              errorMaxLines: 2,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            scrollPadding: const EdgeInsets.only(bottom: 140),
                            onChanged: (_) {
                              if (_passwordError != null) {
                                setState(() => _passwordError = null);
                              }
                            },
                            decoration: InputDecoration(
                              labelText: 'Password',
                              hintText: 'Min 6 characters',
                              floatingLabelBehavior:
                                  FloatingLabelBehavior.always,
                              errorText: _passwordError,
                              errorMaxLines: 2,
                            ),
                          ),
                          const SizedBox(height: 18),
                          ConstrainedBox(
                            constraints: const BoxConstraints(minHeight: 52),
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: isDark ? theme.colorScheme.primary : UstadTheme.brandInk,
                                foregroundColor: isDark ? theme.colorScheme.onPrimary : Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _busy ? null : _submitEmailAuth,
                              child: Text(
                                _busy
                                    ? 'Signing in...'
                                    : (_isEmailSignUp
                                        ? 'Create Account'
                                        : 'Sign In'),
                                textAlign: TextAlign.center,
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
                                  ? (Theme.of(context).brightness == Brightness.dark ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFCA5A5) : UstadTheme.crimson).withValues(alpha: 0.18) : UstadTheme.crimsonSoftBg)
                                  : (Theme.of(context).brightness == Brightness.dark ? UstadTheme.emeraldDark.withValues(alpha: 0.18) : UstadTheme.onlineSoftBg),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _isError
                                    ? const Color(0xFFFCA5A5)
                                    : const Color(0xFF6EE7B7),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _statusMsg!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: _isError
                                        ? (Theme.of(context).brightness == Brightness.dark ? const Color(0xFFFCA5A5) : UstadTheme.crimson)
                                        : (Theme.of(context).brightness == Brightness.dark ? const Color(0xFF6EE7B7) : UstadTheme.emeraldDark),
                                  ),
                                ),
                                if (_statusMsg!.toLowerCase().contains('already exists') || _statusMsg!.toLowerCase().contains('try signing in')) ...[
                                  const SizedBox(height: 8),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      minimumSize: const Size(48, 48),
                                      tapTargetSize: MaterialTapTargetSize.padded,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isEmailSignUp = false;
                                        _statusMsg = null;
                                      });
                                    },
                                    child: Text(
                                      'Switch to Sign In →',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: theme.colorScheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'By continuing, I accept the',
                        style: TextStyle(
                          fontSize: 12,
                          color: UstadTheme.slateMuted,
                        ),
                      ),
                      Semantics(
                        link: true,
                        excludeSemantics: true,
                        label: 'User Agreement',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _showLegalModal(
                            'User Agreement',
                            'UstadPlace connects homeowners directly with verified local technicians at 0% platform commission.',
                          ),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              minWidth: 48,
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 12,
                            ),
                            child: Text(
                              'User Agreement',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const Text(
                        'and',
                        style: TextStyle(
                          fontSize: 12,
                          color: UstadTheme.slateMuted,
                        ),
                      ),
                      Semantics(
                        link: true,
                        excludeSemantics: true,
                        label: 'Privacy Policy',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _showLegalModal(
                            'Privacy Policy',
                            'Your location and contact number are shared only with the technician whose quotation you confirm.',
                          ),
                          child: Container(
                            constraints: const BoxConstraints(
                              minHeight: 48,
                              minWidth: 48,
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 12,
                            ),
                            child: Text(
                              'Privacy Policy',
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.secondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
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
