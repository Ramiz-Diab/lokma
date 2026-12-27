import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/data/labels.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/core/providers.dart';

/// The signed-in customer's "what AI avoids for me" list (empty for guests).
final avoidProvider = Provider<Set<Allergen>>(
  (ref) => ref.watch(myProfileProvider).value?.avoidAllergens ?? const {},
);

/// Saves the list and refreshes everything that depends on it.
Future<void> saveAvoid(WidgetRef ref, Set<Allergen> next) async {
  final session = ref.read(sessionProvider);
  if (session == null) return;
  await ref
      .read(profileRepositoryProvider)
      .update(session.user.id, avoidAllergens: next);
  ref.invalidate(myProfileProvider);
}

/// The allergens in [dish] that the customer avoids. Avoiding either kind of
/// nut also flags the other, because cooks and customers mix them up.
Set<Allergen> avoidHits(Dish dish, Set<Allergen> avoid) {
  if (avoid.isEmpty) return const {};
  final a = {...avoid};
  if (a.contains(Allergen.treeNuts) || a.contains(Allergen.peanuts)) {
    a.addAll(const {Allergen.treeNuts, Allergen.peanuts});
  }
  return dish.allergens.intersection(a);
}

bool isSafeFor(Dish dish, Set<Allergen> avoid) =>
    avoidHits(dish, avoid).isEmpty;

/// "gluten, dairy and nuts" in the current language.
String joinAllergens(Iterable<Allergen> list, AppLocalizations l) {
  final names = list.map((a) => a.label(l)).toList();
  if (names.length <= 1) return names.join();
  final sep = l.localeName == 'ar' ? '، ' : ', ';
  return '${names.sublist(0, names.length - 1).join(sep)}${l.listJoin}${names.last}';
}

/// One-line AI verdict for a dish, or null when the customer avoids nothing.
({String text, bool warn})? avoidFlag(
  Dish dish,
  Set<Allergen> avoid,
  AppLocalizations l,
) {
  if (avoid.isEmpty) return null;
  final hits = avoidHits(dish, avoid);
  if (hits.isNotEmpty) {
    return (text: l.flagHas(joinAllergens(hits, l)), warn: true);
  }
  return (text: l.flagSafe(joinAllergens(avoid, l)), warn: false);
}
