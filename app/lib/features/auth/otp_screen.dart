import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/auth/auth_actions.dart';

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
      final next = await signInWithCode(ref, widget.email, code);
      if (mounted) context.go(next);
    } on FirebaseException catch (e) {
      final err = LokmaError.parse(e.message ?? '');
      if (mounted) {
        setState(() {
          // The server counts the tries; mirror it so the screen locks too.
          if (err?.code == 'CODE_WRONG') {
            _wrong =
                maxAttempts -
                (int.tryParse(err!.details.firstOrNull ?? '') ?? 0);
          } else if (err?.code == 'CODE_LOCKED') {
            _wrong = maxAttempts;
          }
          _error = codeError(e, l);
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
      await sendLoginCode(ref, widget.email);
      if (mounted) {
        setState(() {
          _wrong = 0;
          _error = null;
        });
        _startCountdown();
      }
    } catch (e) {
      if (mounted) showSnack(context, codeError(e, l));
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
