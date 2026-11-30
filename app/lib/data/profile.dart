import 'package:supabase_flutter/supabase_flutter.dart';

class Profile {
  final String id;
  final String fullName;
  final String locale;
  final String? town;
  final bool isAdmin;

  const Profile({
    required this.id,
    required this.fullName,
    required this.locale,
    required this.town,
    required this.isAdmin,
  });

  bool get needsOnboarding => fullName.trim().isEmpty;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: j['id'] as String,
    fullName: (j['full_name'] as String?) ?? '',
    locale: (j['locale'] as String?) ?? 'ar',
    town: j['town'] as String?,
    isAdmin: (j['is_admin'] as bool?) ?? false,
  );
}

class ProfileRepository {
  final SupabaseClient _db;
  ProfileRepository(this._db);

  Future<Profile?> fetch(String userId) async {
    final row = await _db
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();
    return row == null ? null : Profile.fromJson(row);
  }

  Future<void> update(
    String userId, {
    String? fullName,
    String? locale,
    String? town,
  }) async {
    final patch = <String, dynamic>{
      'full_name': ?fullName?.trim(),
      'locale': ?locale,
      'town': ?town?.trim(),
    };
    if (patch.isEmpty) return;
    await _db.from('profiles').update(patch).eq('id', userId);
  }
}
