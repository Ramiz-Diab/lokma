import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/geo.dart';
import 'package:lokma/core/search.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

final _day = DateTime(2026, 12, 3);

Kitchen _k(
  String id,
  String town, {
  KitchenStatus status = KitchenStatus.approved,
  double rating = 0,
}) => Kitchen(
  id: id,
  ownerId: 'o-$id',
  name: 'مطبخ $id',
  bio: '',
  town: town,
  delivers: false,
  deliveryFeeAgorot: 0,
  status: status,
  ratingAvg: rating,
  ratingCount: rating > 0 ? 3 : 0,
);

List<AiRanked> _search(List<MenuItem> menu, String q) =>
    fallbackSearch(menu, q).results;

Dish _d(
  String id,
  String kitchenId, {
  int price = 4000,
  int left = 5,
  String name = '',
  String description = '',
  bool confirmed = true,
}) => Dish(
  id: id,
  kitchenId: kitchenId,
  name: name.isEmpty ? id : name,
  description: description,
  ingredients: '',
  priceAgorot: price,
  tags: const {},
  allergens: const {},
  allergensConfirmedAt: confirmed ? DateTime(2026, 12, 1) : null,
  photoPath: null,
  isActive: true,
  days: [DishDay(dishId: id, day: _day, portionsTotal: 10, portionsLeft: left)],
);

MenuItem _m(Kitchen k, Dish d) => MenuItem(d, k);

void main() {
  group('distance (FR-7)', () {
    test('Yafa is nearer to Nazareth than Kafr Kanna', () {
      final kanna = kitchenDistanceKm(_k('a', 'كفر كنا'), 'الناصرة')!;
      final yafa = kitchenDistanceKm(_k('b', 'يافة الناصرة'), 'الناصرة')!;
      expect(kanna, inInclusiveRange(4, 8));
      expect(yafa, lessThan(kanna));
      expect(kitchenDistanceKm(_k('c', 'الناصرة'), 'الناصرة'), 0);
    });

    test('unknown town gives no distance', () {
      expect(kitchenDistanceKm(_k('a', 'حيفا'), 'الناصرة'), isNull);
      expect(kitchenDistanceKm(_k('a', 'الناصرة'), null), isNull);
    });

    test('saved point wins over the town centre', () {
      final k = Kitchen(
        id: 'p',
        ownerId: 'o',
        name: 'p',
        bio: '',
        town: 'دبورية',
        delivers: false,
        deliveryFeeAgorot: 0,
        status: KitchenStatus.approved,
        ratingAvg: 0,
        ratingCount: 0,
        approxLat: 32.699,
        approxLng: 35.303,
      );
      expect(kitchenDistanceKm(k, 'الناصرة'), lessThan(0.1));
    });

    test('formatKm', () {
      expect(formatKm(1.234), '1.2');
      expect(formatKm(12.6), '13');
    });
  });

  group('nearby kitchens (FR-7)', () {
    final naz = _k('naz', 'الناصرة', rating: 4.0);
    final kanna = _k('kanna', 'كفر كنا', rating: 4.9);
    final menu = [
      _m(kanna, _d('k1', 'kanna')),
      _m(naz, _d('n1', 'naz')),
      _m(naz, _d('n2', 'naz', price: 3000)),
      _m(naz, _d('n3', 'naz', left: 0)),
    ];

    test('nearest first, counting dishes with portions left', () {
      final list = nearbyKitchens(menu, _day, town: 'الناصرة');
      expect(list.map((e) => e.kitchen.id), ['naz', 'kanna']);
      expect(list.first.dishesAvailable, 2, reason: 'sold-out dish skipped');
    });

    test('radius drops kitchens too far away', () {
      final list = nearbyKitchens(menu, _day, town: 'الناصرة', radiusKm: 2);
      expect(list.map((e) => e.kitchen.id), ['naz']);
    });

    test('without a town: everything, best rated first', () {
      final list = nearbyKitchens(menu, _day);
      expect(list.map((e) => e.kitchen.id), ['kanna', 'naz']);
      expect(list.every((e) => e.distanceKm == null), isTrue);
    });

    test('filters keep a kitchen only if one of its dishes passes', () {
      final list = nearbyKitchens(
        menu,
        _day,
        town: 'الناصرة',
        keep: (m) => m.dish.priceAgorot <= 3000,
      );
      expect(list.map((e) => e.kitchen.id), ['naz']);
      expect(list.single.dishesAvailable, 1);
    });
  });

  group('order again (FR-21, US-10)', () {
    final k = _k('a', 'الناصرة');
    OrderItem item(String id, int qty) => OrderItem(
      dishId: id,
      dishName: 'طبق $id',
      qty: qty,
      unitPriceAgorot: 0,
    );

    test('all available: same dishes and quantities', () {
      final plan = planReorder(
        [item('x', 2), item('y', 1)],
        {'x': _m(k, _d('x', 'a')), 'y': _m(k, _d('y', 'a'))},
        _day,
      );
      expect(plan.cart.items, {'x': 2, 'y': 1});
      expect(plan.unavailable, isEmpty);
    });

    test('sold out, deleted or unconfirmed dishes are named and skipped', () {
      final plan = planReorder(
        [item('x', 1), item('gone', 1), item('out', 1), item('raw', 1)],
        {
          'x': _m(k, _d('x', 'a')),
          'out': _m(k, _d('out', 'a', left: 0)),
          'raw': _m(k, _d('raw', 'a', confirmed: false)),
        },
        _day,
      );
      expect(plan.cart.items, {'x': 1});
      expect(plan.unavailable, ['طبق gone', 'طبق out', 'طبق raw']);
    });

    test('quantity is capped at the portions left', () {
      final plan = planReorder(
        [item('x', 4)],
        {'x': _m(k, _d('x', 'a', left: 2))},
        _day,
      );
      expect(plan.cart.items, {'x': 2});
    });

    test('a suspended kitchen gives an empty cart', () {
      final off = _k('a', 'الناصرة', status: KitchenStatus.suspended);
      final plan = planReorder(
        [item('x', 1)],
        {'x': _m(off, _d('x', 'a'))},
        _day,
      );
      expect(plan.cart.isEmpty, isTrue);
    });
  });

  group('keyword fallback search (US-2)', () {
    final k = _k('a', 'الناصرة');
    final menu = [
      _m(k, _d('1', 'a', name: 'مقلوبة دجاج', description: 'رز وباذنجان')),
      _m(k, _d('2', 'a', name: 'شوربة عدس')),
      _m(k, _d('3', 'a', name: 'دجاج محشي', description: 'رز')),
    ];

    test('more matching words rank first', () {
      final r = _search(menu, 'دجاج مع رز');
      expect(r.map((x) => x.dishId), ['1', '3']);
      expect(r.first.reasons.map((x) => x.code), everyElement('keyword'));
    });

    test('Arabic spelling variants match', () {
      final m = [_m(k, _d('1', 'a', name: 'مجدّرة مع بصل'))];
      expect(_search(m, 'مجدره').map((x) => x.dishId), ['1']);
    });

    test('too short or no match gives nothing', () {
      expect(_search(menu, 'x'), isEmpty);
      expect(_search(menu, 'سمك'), isEmpty);
    });

    test('at most 10 results', () {
      final many = [
        for (var i = 0; i < 15; i++) _m(k, _d('$i', 'a', name: 'كبة $i')),
      ];
      expect(_search(many, 'كبة').length, 10);
    });
  });
}
