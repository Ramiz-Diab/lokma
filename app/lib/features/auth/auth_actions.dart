import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/l10n/app_localizations.dart';

/// Sign-in: a 6-digit code by email, or Google. Both are free; there is no
/// phone-number sign-in. The code is sent and checked by Cloud Functions
/// (sendLoginCode / verifyLoginCode), which return a Firebase sign-in token.
Future<void> sendLoginCode(WidgetRef ref, String email) =>
    ref.read(backendProvider).call('sendLoginCode', {'email': email});

/// Checks the code and signs in. Returns where to go next.
Future<String> signInWithCode(WidgetRef ref, String email, String code) async {
  final b = ref.read(backendProvider);
  final r = await b.call('verifyLoginCode', {'email': email, 'code': code});
  final cred = await b.auth.signInWithCustomToken(r['token'] as String);
  final profile = await ref
      .read(profileRepositoryProvider)
      .fetch(cred.user!.uid);
  return profile == null || profile.needsOnboarding ? '/onboarding' : '/';
}

/// The message for a code that didn't work (wrong, locked, expired, too soon).
String codeError(Object e, AppLocalizations l) {
  final err = e is FirebaseException ? LokmaError.parse(e.message ?? '') : null;
  return switch (err?.code) {
    'CODE_WRONG' => l.otpWrongLeft(
      int.tryParse(err!.details.firstOrNull ?? '') ?? 0,
    ),
    'CODE_LOCKED' || 'TOO_MANY' => l.otpLocked,
    'CODE_EXPIRED' => l.otpInvalid,
    'TOO_SOON' => l.otpTooSoon,
    'BAD_EMAIL' => l.emailInvalid,
    _ => friendlyError(e, l),
  };
}
