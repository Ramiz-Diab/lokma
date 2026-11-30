import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/profile.dart';

final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

/// Emits on every sign-in / sign-out / token refresh.
final authStateProvider = StreamProvider<AuthState>(
  (ref) => ref.watch(supabaseProvider).auth.onAuthStateChange,
);

final sessionProvider = Provider<Session?>((ref) {
  ref.watch(authStateProvider);
  return ref.watch(supabaseProvider).auth.currentSession;
});

final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ProfileRepository(ref.watch(supabaseProvider)),
);

/// The signed-in user's profile, or null when browsing as a guest.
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
