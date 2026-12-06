import 'dart:async';

import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// Shown right after sign up (and on later launches) until the user has
/// tapped the link in their verification email.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const _resendCooldown = 60;

  Timer? _poll;
  Timer? _ticker;
  int _secondsLeft = _resendCooldown; // an email was just sent
  bool _checking = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _startCooldown();
    // Quietly check every few seconds so the app moves on by itself once the
    // link has been tapped (AuthGate swaps this screen for Home).
    _poll = Timer.periodic(
      const Duration(seconds: 4),
      (_) => AuthService.instance.refreshEmailVerified().catchError((_) => false),
    );
  }

  @override
  void dispose() {
    _poll?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  void _startCooldown() {
    _ticker?.cancel();
    _secondsLeft = _resendCooldown; // callers rebuild via setState
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) t.cancel();
    });
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _checkNow() async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final verified = await AuthService.instance.refreshEmailVerified();
      if (!verified && mounted) {
        _snack("We haven't seen your verification yet. Tap the link in the email, then try again.");
      }
    } catch (e) {
      if (mounted) _snack(AuthService.message(e));
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resend() async {
    if (_resending || _secondsLeft > 0) return;
    setState(() => _resending = true);
    try {
      await AuthService.instance.sendEmailVerification();
      if (!mounted) return;
      _startCooldown();
      _snack('Verification email sent to ${widget.email}');
    } catch (e) {
      if (mounted) _snack(AuthService.message(e));
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canResend = _secondsLeft <= 0 && !_resending;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppTheme.screenPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: AppTheme.peachBg,
                      child: Icon(
                        Icons.mark_email_unread_outlined,
                        size: 44,
                        color: AppTheme.primaryOrange,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Semantics(
                    header: true,
                    child: const Text(
                      'Check your email',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'To finish signing up, tap the verification link we sent to',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppTheme.textSecondary, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      border: Border.all(color: AppTheme.border),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      widget.email,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const _Tip(
                    icon: Icons.folder_open_outlined,
                    text: "Can't find it? Check your spam or promotions folder.",
                  ),
                  const SizedBox(height: 8),
                  const _Tip(
                    icon: Icons.bolt_outlined,
                    text: "Once you've tapped the link, we'll sign you in automatically.",
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: _checking ? null : _checkNow,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryOrange,
                      foregroundColor: Colors.white,
                    ),
                    child: _checking
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            "I've verified my email",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: canResend ? _resend : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(AppTheme.buttonHeight),
                      foregroundColor: AppTheme.primaryOrange,
                      side: BorderSide(
                        color: canResend
                            ? AppTheme.primaryOrange
                            : AppTheme.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: Text(
                      _secondsLeft > 0
                          ? 'Resend email in ${_secondsLeft}s'
                          : 'Resend email',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => AuthService.instance.signOut(),
                    child: const Text('Use a different email'),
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

class _Tip extends StatelessWidget {
  const _Tip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: AppTheme.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
