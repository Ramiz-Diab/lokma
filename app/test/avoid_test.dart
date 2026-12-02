import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/profile.dart';
import 'package:lokma/l10n/app_localizations.dart';

Dish _dish(Set<Allergen> allergens) => Dish(
  id: 'd',
  kitchenId: 'k',
  name: 'مقلوبة',
  description: '',
  ingredients: '',
  priceAgorot: 4500,
  tags: const {},
  allergens: allergens,
  allergensConfirmedAt: DateTime(2026, 12, 1),
  photoPath: null,
  isActive: true,
);

void main() {
  test('a dish is unsafe when it has anything the customer avoids', () {
    final d = _dish({Allergen.gluten, Allergen.dairy});
    expect(avoidHits(d, {Allergen.dairy}), {Allergen.dairy});
    expect(isSafeFor(d, {Allergen.sesame}), isTrue);
    expect(isSafeFor(d, const {}), isTrue);
  });

  test('avoiding one kind of nut also flags the other', () {
    expect(isSafeFor(_dish({Allergen.peanuts}), {Allergen.treeNuts}), isFalse);
    expect(isSafeFor(_dish({Allergen.treeNuts}), {Allergen.peanuts}), isFalse);
  });

  test('the AI verdict line, in all three languages', () async {
    for (final code in ['ar', 'he', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      final warn = avoidFlag(_dish({Allergen.dairy}), {Allergen.dairy}, l)!;
      expect(warn.warn, isTrue);
      final safe = avoidFlag(_dish({Allergen.dairy}), {Allergen.gluten}, l)!;
      expect(safe.warn, isFalse);
      expect(avoidFlag(_dish({}), const {}, l), isNull);
    }
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(
      joinAllergens([Allergen.gluten, Allergen.dairy, Allergen.sesame], ar),
      'غلوتين (قمح)، حليب ومشتقاته وسمسم/طحينة',
    );
  });

  test('profile reads the avoid list and ignores unknown values', () {
    final p = Profile.fromJson({
      'id': 'u',
      'full_name': 'سارة',
      'avoid_allergens': ['tree_nuts', 'unicorn'],
    });
    expect(p.avoidAllergens, {Allergen.treeNuts});
    expect(Profile.fromJson({'id': 'u'}).avoidAllergens, isEmpty);
  });
}
