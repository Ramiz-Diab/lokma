import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

class Profile {
  final String id;
  final String fullName;
  final String locale;
  final String? town;
  final bool isAdmin;

  /// Allergens the AI hides and warns about for this customer (private).
  final Set<Allergen> avoidAllergens;

  const Profile({
    required this.id,
    required this.fullName,
    required this.locale,
    required this.town,
    required this.isAdmin,
    this.avoidAllergens = const {},
  });

  bool get needsOnboarding => fullName.trim().isEmpty;

  factory Profile.fromJson(Map<String, dynamic> j) => Profile(
    id: j['id'] as String,
    fullName: (j['full_name'] as String?) ?? '',
    locale: (j['locale'] as String?) ?? 'ar',
    town: j['town'] as String?,
    isAdmin: (j['is_admin'] as bool?) ?? false,
    avoidAllergens: ((j['avoid_allergens'] as List?) ?? const [])
        .whereType<String>()
        .where((s) => Allergen.values.any((a) => a.db == s))
        .map(Allergen.fromDb)
        .toSet(),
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
    Set<Allergen>? avoidAllergens,
  }) async {
    final patch = <String, dynamic>{
      'full_name': ?fullName?.trim(),
      'locale': ?locale,
      'town': ?town?.trim(),
      'avoid_allergens': ?avoidAllergens?.map((a) => a.db).toList(),
    };
    if (patch.isEmpty) return;
    await _db.from('profiles').update(patch).eq('id', userId);
  }
}
