import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/search.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

const _kitchen = Kitchen(
  id: 'k1',
  ownerId: 'o1',
  name: 'مطبخ',
  bio: '',
  town: 'الناصرة',
  delivers: false,
  deliveryFeeAgorot: 0,
  status: KitchenStatus.approved,
  ratingAvg: 0,
  ratingCount: 0,
);

MenuItem _m(
  String id,
  String name, {
  String ingredients = '',
  Set<Allergen> allergens = const {},
  Set<DishTag> tags = const {},
}) => MenuItem(
  Dish(
    id: id,
    kitchenId: 'k1',
    name: name,
    description: '',
    ingredients: ingredients,
    priceAgorot: 3500,
    tags: tags,
    allergens: allergens,
    allergensConfirmedAt: DateTime(2026, 12, 1),
    photoPath: null,
    isActive: true,
  ),
  _kitchen,
);

final _menu = [
  _m(
    'knafeh',
    'كنافة حلو',
    ingredients: 'جبنة، مكسرات',
    allergens: {Allergen.dairy, Allergen.treeNuts},
    tags: {DishTag.sweet},
  ),
  _m(
    'peanut',
    'حلو فول سوداني',
    allergens: {Allergen.peanuts},
    tags: {DishTag.sweet},
  ),
  _m('rice', 'رز بحليب حلو', allergens: {Allergen.dairy}),
  _m('fish', 'سمك مشوي', allergens: {Allergen.fish}, tags: {DishTag.fish}),
  _m('chicken', 'دجاج محشي', tags: {DishTag.chicken}),
  _m('kebab', 'كباب لحمة', ingredients: 'بصل', tags: {DishTag.meat}),
];

Set<String> _ids(String q) =>
    fallbackSearch(_menu, q).results.map((r) => r.dishId).toSet();

void main() {
  test('"without nuts" never returns a dish with either nut (FR-103)', () {
    for (final q in [
      'حلو بدون مكسرات',
      'حلو بلا مكسرات',
      'حلو من غير مكسرات',
      'حلو بدون أي مكسرات',
      'حلو ما بدي مكسرات',
      'حلو بدون فول سوداني',
      'حلو، عندي حساسية مكسرات',
    ]) {
      expect(_ids(q), {'rice'}, reason: q);
    }
    for (final q in [
      'בלי אגוזים',
      'אני אלרגי לאגוזים',
      'לא רוצה אגוזים',
      'without nuts',
      'no nuts please',
      'nut-free',
      "I don't want any nuts",
      'I am allergic to peanuts',
    ]) {
      expect(_ids(q), {'rice', 'fish', 'chicken', 'kebab'}, reason: q);
    }
  });

  test('a list of refusals covers every item', () {
    expect(_ids('بدون سمك وحليب ومكسرات'), {'chicken', 'kebab'});
    expect(_ids('no milk, fish or nuts'), {'chicken', 'kebab'});
    expect(_ids('بدون بصل وسمك'), {'knafeh', 'peanut', 'rice', 'chicken'});
  });

  test('refused kinds of dish and plain ingredients', () {
    expect(_ids('بدون لحمة'), {'knafeh', 'peanut', 'rice', 'fish'});
    expect(_ids('no red meat'), isNot(contains('kebab')));
    expect(_ids('no red meat'), contains('chicken'));
    expect(_ids('دجاج بدون لحمة'), {'chicken'});
    expect(_ids('بدون بصل'), isNot(contains('kebab')));
  });

  test('what is wanted is still searched for', () {
    expect(_ids('سمك بدون مكسرات'), {'fish'});
    expect(_ids('بدون سمك، بدي لحمة'), {'kebab'});
    expect(_ids('كنافة'), {'knafeh'});
  });

  test('the answer says what was left out', () {
    final r = fallbackSearch(_menu, 'حلو بدون مكسرات');
    expect(r.usedModel, isFalse);
    expect(r.intent.excludeAllergens, {Allergen.treeNuts, Allergen.peanuts});
    expect(r.results.single.reasons.map((x) => x.code), ['keyword', 'without']);
  });
}
