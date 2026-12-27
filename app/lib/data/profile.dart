import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:lokma/core/backend.dart';
import 'package:lokma/data/models.dart';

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
  final Backend _b;
  ProfileRepository(this._b);

  DocumentReference<Map<String, dynamic>> _doc(String id) =>
      _b.db.doc('profiles/$id');

  /// The user's profile. A first sign-in creates an empty one (the app then
  /// shows onboarding to fill in the name).
  Future<Profile?> fetch(String userId) async {
    final ref = _doc(userId);
    var snap = await ref.get();
    if (!snap.exists && userId == _b.uid) {
      await ref.set({
        'full_name': '',
        'locale': 'ar',
        'town': null,
        'avoid_allergens': <String>[],
        'created_at': FieldValue.serverTimestamp(),
      });
      snap = await ref.get();
    }
    return snap.exists ? Profile.fromJson(docJson(snap)) : null;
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
    await _doc(userId).update(patch);
  }
}
