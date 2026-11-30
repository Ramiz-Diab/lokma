import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/features/kitchen/dish_edit_screen.dart';

void main() {
  test('parsePriceAgorot', () {
    expect(parsePriceAgorot('45'), 4500);
    expect(parsePriceAgorot('45.5'), 4550);
    expect(parsePriceAgorot('45,5'), 4550);
    expect(parsePriceAgorot('٤٥'), 4500);
    expect(parsePriceAgorot('0'), isNull);
    expect(parsePriceAgorot('1001'), isNull);
    expect(parsePriceAgorot('abc'), isNull);
  });

  test('Dish.fromJson maps enums, allergen confirmation and days', () {
    final d = Dish.fromJson({
      'id': 'd1',
      'kitchen_id': 'k1',
      'name': 'مقلوبة',
      'description': null,
      'ingredients': 'رز، لوز',
      'price_agorot': 4500,
      'tags': ['hearty', 'chicken'],
      'allergens': ['tree_nuts', 'dairy'],
      'allergens_confirmed_at': '2026-11-30T10:00:00Z',
      'photo_path': null,
      'is_active': true,
      'dish_days': [
        {
          'dish_id': 'd1',
          'day': '2026-11-30',
          'portions_total': 8,
          'portions_left': 3,
        },
      ],
    });
    expect(d.tags, {DishTag.hearty, DishTag.chicken});
    expect(d.allergens, {Allergen.treeNuts, Allergen.dairy});
    expect(d.allergensConfirmed, isTrue);
    expect(d.dayOf(DateTime(2026, 11, 30))!.sold, 5);
    expect(d.dayOf(DateTime(2026, 12, 1)), isNull);
  });

  test('DishInput only sends a confirmation when the cook confirmed', () {
    const base = DishInput(
      name: ' كبة ',
      description: '',
      ingredients: 'برغل',
      priceAgorot: 4000,
      tags: {DishTag.meat},
      allergens: {Allergen.gluten, Allergen.treeNuts},
      allergensConfirmed: false,
    );
    final j = base.toJson();
    expect(j['name'], 'كبة');
    expect(j['allergens'], containsAll(['gluten', 'tree_nuts']));
    expect(j['allergens_confirmed_at'], isNull);

    const confirmed = DishInput(
      name: 'كبة',
      description: '',
      ingredients: 'برغل',
      priceAgorot: 4000,
      tags: {},
      allergens: {},
      allergensConfirmed: true,
    );
    expect(confirmed.toJson()['allergens_confirmed_at'], isNotNull);
  });
}
