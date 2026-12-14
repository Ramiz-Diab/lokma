import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/app_localizations.dart';

/// Sign-in: a 6-digit code by email, or Google. Both are free (no SMS provider).
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _c = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l = AppLocalizations.of(context);
    final email = normalizeEmail(_c.text);
    if (email == null) {
      setState(() => _error = l.emailInvalid);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await ref.read(supabaseProvider).auth.signInWithOtp(email: email);
      if (mounted) context.push('/login/otp', extra: email);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Opens Google's sign-in page. On return the session arrives through the
  /// auth stream and the router moves on (to onboarding for a new user).
  Future<void> _google() async {
    final l = AppLocalizations.of(context);
    setState(() => _error = null);
    try {
      await ref
          .read(supabaseProvider)
          .auth
          .signInWithOAuth(
            OAuthProvider.google,
            redirectTo: kIsWeb ? Uri.base.origin : Env.authRedirectMobile,
          );
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, l));
    }
  }

  /// Local stack only: signs in with a test account's fixed code in one tap.
  Future<void> _devLogin(DevAccount a) async {
    final l = AppLocalizations.of(context);
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final auth = ref.read(supabaseProvider).auth;
      await auth.signInWithOtp(phone: a.phone);
      final res = await auth.verifyOTP(
        type: OtpType.sms,
        phone: a.phone,
        token: a.code,
      );
      final user = res.user;
      if (user == null) throw const AuthException('no user');
      final profile = await ref.read(profileRepositoryProvider).fetch(user.id);
      if (!mounted) return;
      context.go(
        profile == null || profile.needsOnboarding ? '/onboarding' : '/',
      );
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              l.appName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: LokmaColors.terracotta,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              l.loginTitle,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              l.loginSubtitle,
              style: const TextStyle(color: LokmaColors.muted),
            ),
            const SizedBox(height: 20),
            TextField(
              key: const Key('emailField'),
              controller: _c,
              keyboardType: TextInputType.emailAddress,
              textDirection: TextDirection.ltr,
              autofocus: true,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              onSubmitted: (_) => _send(),
              onChanged: (_) => setState(() => _error = null),
              decoration: InputDecoration(
                labelText: l.emailLabel,
                hintText: l.emailHint,
                errorText: _error,
                prefixIcon: const Icon(Icons.alternate_email),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            BusyButton(
              key: const Key('sendCode'),
              label: l.sendCode,
              busy: _busy,
              // US-7: inactive until the address looks like an email.
              onPressed: normalizeEmail(_c.text) == null ? null : _send,
            ),
            if (Env.googleSignIn) ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Expanded(child: Divider()),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      l.orWord,
                      style: const TextStyle(color: LokmaColors.muted),
                    ),
                  ),
                  const Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                key: const Key('googleSignIn'),
                icon: const Text(
                  'G',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                ),
                label: Text(l.continueWithGoogle),
                onPressed: _busy ? null : _google,
              ),
            ],
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('continueAsGuest'),
              onPressed: () => context.go('/'),
              child: Text(l.continueAsGuest),
            ),
            if (Env.isLocal) ...[
              const SizedBox(height: 28),
              Text(
                l.devAccountsTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: LokmaColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('devLoginSeller'),
                      icon: const Icon(Icons.storefront_outlined, size: 18),
                      label: Text(l.loginAsSeller),
                      onPressed: _busy ? null : () => _devLogin(devSeller),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('devLoginShopper'),
                      icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                      label: Text(l.loginAsShopper),
                      onPressed: _busy ? null : () => _devLogin(devShopper),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class OtpScreen extends ConsumerStatefulWidget {
  final String email;
  const OtpScreen({super.key, required this.email});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  /// US-7: 5 wrong codes lock this screen; "resend" opens after 60 seconds.
  /// The server enforces its own limits too (NFR-5).
  static const maxAttempts = 5;
  static const resendAfter = 60;

  final _c = TextEditingController();
  String? _error;
  bool _busy = false;
  int _wrong = 0;
  int _resendIn = resendAfter;
  Timer? _timer;

  bool get _locked => _wrong >= maxAttempts;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    setState(() => _resendIn = resendAfter);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendIn <= 1) t.cancel();
      if (mounted) setState(() => _resendIn--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final l = AppLocalizations.of(context);
    if (_locked) return;
    final code = asciiDigits(_c.text.trim());
    if (code.length != 6) {
      setState(() => _error = l.otpInvalid);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      final res = await ref
          .read(supabaseProvider)
          .auth
          .verifyOTP(type: OtpType.email, email: widget.email, token: code);
      final user = res.user;
      if (user == null) throw const AuthException('no user');
      final profile = await ref.read(profileRepositoryProvider).fetch(user.id);
      if (!mounted) return;
      context.go(
        profile == null || profile.needsOnboarding ? '/onboarding' : '/',
      );
    } on AuthException {
      if (mounted) {
        setState(() {
          _wrong++;
          _error = _locked ? l.otpLocked : l.otpWrongLeft(maxAttempts - _wrong);
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    if (_resendIn > 0) return;
    try {
      await ref.read(supabaseProvider).auth.signInWithOtp(email: widget.email);
      if (mounted) _startCountdown();
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              l.otpTitle,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              l.otpSubtitle(widget.email),
              style: const TextStyle(color: LokmaColors.muted),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _c,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              textAlign: TextAlign.center,
              autofocus: true,
              maxLength: 6,
              autofillHints: const [AutofillHints.oneTimeCode],
              style: const TextStyle(
                fontSize: 28,
                letterSpacing: 10,
                fontWeight: FontWeight.w700,
              ),
              onChanged: (v) {
                if (asciiDigits(v).length == 6) _verify();
              },
              decoration: InputDecoration(
                labelText: l.otpLabel,
                errorText: _error,
                counterText: '',
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            BusyButton(
              key: const Key('verifyCode'),
              label: l.verify,
              busy: _busy,
              onPressed: _locked ? null : _verify,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(l.changeEmail),
                ),
                TextButton(
                  key: const Key('resendCode'),
                  onPressed: _resendIn > 0 ? null : _resend,
                  child: Text(
                    _resendIn > 0 ? l.resendIn(_resendIn) : l.resendCode,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
