import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/data/profile.dart';
import 'package:lokma/core/backend.dart';

final backendProvider = Provider<Backend>((ref) => Backend.instance());

/// Emits on every sign-in / sign-out.
final authStateProvider = StreamProvider<User?>(
  (ref) => ref.watch(backendProvider).auth.authStateChanges(),
);

/// The signed-in user (`session.user.id`), or null for a guest.
class SessionUser {
  final String id;
  final String? email;
  const SessionUser(this.id, this.email);
}

class Session {
  final SessionUser user;
  const Session(this.user);
}

final sessionProvider = Provider<Session?>((ref) {
  ref.watch(authStateProvider);
  final u = ref.watch(backendProvider).auth.currentUser;
  return u == null ? null : Session(SessionUser(u.uid, u.email));
});

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(backendProvider)),
);

/// The signed-in user's profile (created on first sign-in), or null for a guest.
final myProfileProvider = FutureProvider<Profile?>((ref) async {
  final session = ref.watch(sessionProvider);
  if (session == null) return null;
  return ref.watch(profileRepositoryProvider).fetch(session.user.id);
});

/// App language. Arabic by default; synced to the profile when signed in.
class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final profile = ref.watch(myProfileProvider).value;
    return Locale(profile?.locale ?? 'ar');
  }

  Future<void> set(String code) async {
    state = Locale(code);
    final session = ref.read(sessionProvider);
    if (session != null) {
      await ref
          .read(profileRepositoryProvider)
          .update(session.user.id, locale: code);
    }
  }
}

final localeProvider = NotifierProvider<LocaleController, Locale>(
  LocaleController.new,
);
