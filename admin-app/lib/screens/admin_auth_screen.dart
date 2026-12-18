import 'package:flutter/material.dart';
import '../services/admin_supabase_service.dart';
import '../theme/admin_theme.dart';

class AdminAuthScreen extends StatefulWidget {
  final VoidCallback onAuthenticated;

  const AdminAuthScreen({super.key, required this.onAuthenticated});

  @override
  State<AdminAuthScreen> createState() => _AdminAuthScreenState();
}

class _AdminAuthScreenState extends State<AdminAuthScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _mfaCtrl = TextEditingController();

  bool _busy = false;
  bool _obscurePassword = true;
  String? _mfaFactorId;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _mfaCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCredentials() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await AdminSupabaseService.instance.signInAdmin(
      email: _emailCtrl.text,
      password: _passwordCtrl.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) {
      widget.onAuthenticated();
    } else if (res.mfaRequired && res.factorId != null) {
      setState(() {
        _mfaFactorId = res.factorId;
        _error = null;
      });
    } else {
      setState(() => _error = res.error ?? 'Authentication failed.');
    }
  }

  Future<void> _submitMfa() async {
    if (_busy || _mfaFactorId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await AdminSupabaseService.instance.verifyMfaCode(
      factorId: _mfaFactorId!,
      code: _mfaCtrl.text,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (res.ok) {
      widget.onAuthenticated();
    } else {
      setState(() => _error = res.error ?? 'Invalid authenticator code.');
    }
  }

  void _openDemoSandbox() {
    AdminSupabaseService.instance.enterDemoSandbox();
    widget.onAuthenticated();
  }

  @override
  Widget build(BuildContext context) {
    final isMfaStep = _mfaFactorId != null;

    return Scaffold(
      backgroundColor: AdminPalette.canvas,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AdminPalette.card,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AdminPalette.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                AdminPalette.orange,
                                AdminPalette.orangeDark,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(
                            Icons.bolt_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'UstadPlace Admin',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                              Text(
                                'Unified Command for Customer & Pro Apps',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AdminPalette.mutedInk,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    if (!isMfaStep) ...[
                      const Text(
                        'Admin Email',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'admin@ustadplace.pk',
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Password',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _passwordCtrl,
                        obscureText: _obscurePassword,
                        onSubmitted: (_) => _submitCredentials(),
                        decoration: InputDecoration(
                          hintText: '••••••••••••',
                          suffixIcon: IconButton(
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                    ] else ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AdminPalette.skySoft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Text(
                          '2FA verification is enabled on this admin account. Enter your 6-digit authenticator code.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AdminPalette.sky,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Authenticator Code',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _mfaCtrl,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                        onSubmitted: (_) => _submitMfa(),
                        decoration: const InputDecoration(
                          hintText: '123456',
                          counterText: '',
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AdminPalette.roseSoft,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AdminPalette.roseBorder),
                        ),
                        child: Text(
                          _error!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AdminPalette.rose,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: _busy ? null : (isMfaStep ? _submitMfa : _submitCredentials),
                      child: _busy
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isMfaStep ? 'Verify 2FA & Enter' : 'Sign In to Admin Command'),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: AdminPalette.hairline, height: 1),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _openDemoSandbox,
                      icon: const Icon(Icons.play_circle_outline, size: 18),
                      label: const Text('Explore Live Admin Demo'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
