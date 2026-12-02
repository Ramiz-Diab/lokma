import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/models.dart';

Kitchen _k(String id) => Kitchen(
  id: id,
  ownerId: 'o-$id',
  name: 'مطبخ $id',
  bio: '',
  town: 'الناصرة',
  delivers: false,
  deliveryFeeAgorot: 0,
  status: KitchenStatus.approved,
  ratingAvg: 0,
  ratingCount: 0,
);

Dish _d(String id, int price) => Dish(
  id: id,
  kitchenId: 'k',
  name: id,
  description: '',
  ingredients: '',
  priceAgorot: price,
  tags: const {},
  allergens: const {},
  allergensConfirmedAt: DateTime(2026, 12, 1),
  photoPath: null,
  isActive: true,
);

void main() {
  final today = DateTime(2026, 12, 2, 15, 30);
  final a = _k('a');

  test('adds dishes, merges repeats and totals in agorot', () {
    var c = Cart.empty
        .add(a, today, _d('maqluba', 4500), 2, maxQty: 5)
        .add(a, today, _d('soup', 2000), 1, maxQty: 5)
        .add(a, today, _d('maqluba', 4500), 1, maxQty: 5);
    expect(c.lines.length, 2);
    expect(c.count, 4);
    expect(c.subtotalAgorot, 3 * 4500 + 2000);
    expect(c.items, {'maqluba': 3, 'soup': 1});
    expect(c.day, DateTime(2026, 12, 2), reason: 'time of day is dropped');
  });

  test('never more than the portions left', () {
    final c = Cart.empty.add(a, today, _d('x', 100), 9, maxQty: 3);
    expect(c.qtyOf('x'), 3);
    expect(c.setQty('x', 10).qtyOf('x'), 3);
  });

  test('one kitchen and one day per cart', () {
    final c = Cart.empty.add(a, today, _d('x', 100), 1, maxQty: 3);
    expect(c.conflictWith(a, today), CartConflict.none);
    expect(c.conflictWith(_k('b'), today), CartConflict.otherKitchen);
    expect(
      c.conflictWith(a, today.add(const Duration(days: 1))),
      CartConflict.otherDay,
    );
    final replaced = c.add(_k('b'), today, _d('y', 200), 1, maxQty: 3);
    expect(replaced.kitchen!.id, 'b');
    expect(replaced.items, {'y': 1});
  });

  test('removing the last line empties the cart and forgets the kitchen', () {
    final c = Cart.empty.add(a, today, _d('x', 100), 1, maxQty: 3);
    final empty = c.setQty('x', 0);
    expect(empty.isEmpty, isTrue);
    expect(empty.kitchen, isNull);
    expect(c.removeWhere((d) => d.id == 'x').isEmpty, isTrue);
  });

  test('stops at the server limit of 20 dishes per order', () {
    var c = Cart.empty;
    for (var i = 0; i < 25; i++) {
      c = c.add(a, today, _d('d$i', 100), 1, maxQty: 5);
    }
    expect(c.lines.length, Cart.maxLines);
  });
}
