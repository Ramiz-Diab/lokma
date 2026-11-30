import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../l10n/app_localizations.dart';

class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key});

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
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
    final phone = normalizeIsraeliMobile(_c.text);
    if (phone == null) {
      setState(() => _error = l.phoneInvalid);
      return;
    }
    setState(() {
      _error = null;
      _busy = true;
    });
    try {
      await ref.read(supabaseProvider).auth.signInWithOtp(phone: phone);
      if (mounted) context.push('/login/otp', extra: phone);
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
              key: const Key('phoneField'),
              controller: _c,
              keyboardType: TextInputType.phone,
              textDirection: TextDirection.ltr,
              autofocus: true,
              onSubmitted: (_) => _send(),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩+\-\s]')),
              ],
              decoration: InputDecoration(
                labelText: l.phoneLabel,
                hintText: l.phoneHint,
                errorText: _error,
                prefixIcon: const Icon(Icons.phone_iphone),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            BusyButton(label: l.sendCode, busy: _busy, onPressed: _send),
          ],
        ),
      ),
    );
  }
}

class OtpScreen extends ConsumerStatefulWidget {
  final String phone;
  const OtpScreen({super.key, required this.phone});

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _c = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final l = AppLocalizations.of(context);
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
          .verifyOTP(type: OtpType.sms, phone: widget.phone, token: code);
      final user = res.user;
      if (user == null) throw const AuthException('no user');
      final profile = await ref.read(profileRepositoryProvider).fetch(user.id);
      if (!mounted) return;
      context.go(
        profile == null || profile.needsOnboarding ? '/onboarding' : '/',
      );
    } on AuthException {
      if (mounted) setState(() => _error = l.otpInvalid);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    final l = AppLocalizations.of(context);
    try {
      await ref.read(supabaseProvider).auth.signInWithOtp(phone: widget.phone);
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
              l.otpSubtitle(displayIsraeliMobile(widget.phone)),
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
            BusyButton(label: l.verify, busy: _busy, onPressed: _verify),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: () => context.pop(),
                  child: Text(l.changeNumber),
                ),
                TextButton(onPressed: _resend, child: Text(l.resendCode)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
