import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/auth/auth_actions.dart';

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
      await sendLoginCode(ref, email);
      if (mounted) context.push('/login/otp', extra: email);
    } catch (e) {
      if (mounted) setState(() => _error = codeError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Google sign-in through Firebase Authentication. The router then moves on
  /// (to onboarding for a new user).
  Future<void> _google() async {
    final l = AppLocalizations.of(context);
    setState(() => _error = null);
    try {
      final auth = ref.read(backendProvider).auth;
      final provider = GoogleAuthProvider();
      final cred = kIsWeb
          ? await auth.signInWithPopup(provider)
          : await auth.signInWithProvider(provider);
      final profile = await ref
          .read(profileRepositoryProvider)
          .fetch(cred.user!.uid);
      if (!mounted) return;
      context.go(
        profile == null || profile.needsOnboarding ? '/onboarding' : '/',
      );
    } on FirebaseAuthException catch (e) {
      // Closing Google's window is not an error worth showing.
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'web-context-canceled') {
        return;
      }
      if (mounted) setState(() => _error = friendlyError(e, l));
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
      await sendLoginCode(ref, a.email);
      final next = await signInWithCode(ref, a.email, a.code);
      if (mounted) context.go(next);
    } catch (e) {
      if (mounted) setState(() => _error = codeError(e, l));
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
