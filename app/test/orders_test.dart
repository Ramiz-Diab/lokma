import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/f5_kitchen_orders/kitchen_orders_view.dart';
import 'package:lokma/features/orders/order_alerts.dart';

LokmaOrder _o(String id, OrderStatus s, {int day = 0, int createdMin = 0}) =>
    LokmaOrder(
      id: id,
      number: 1,
      customerId: 'c',
      customerName: 'ليلى',
      kitchenId: 'k',
      kitchenName: 'مطبخ',
      forDay: DateTime(2026, 12, 1 + day),
      fulfilment: Fulfilment.pickup,
      deliveryAddress: null,
      note: '',
      status: s,
      subtotalAgorot: 4500,
      deliveryFeeAgorot: 0,
      totalAgorot: 4500,
      createdAt: DateTime(2026, 12, 1, 10, createdMin),
      items: const [],
    );

void main() {
  test('OrderStatus maps picked_up both ways', () {
    expect(OrderStatus.fromDb('picked_up'), OrderStatus.pickedUp);
    expect(OrderStatus.pickedUp.db, 'picked_up');
    expect(OrderStatus.sent.isFinal, isFalse);
    expect(OrderStatus.rejected.isFinal, isTrue);
  });

  test('diffStatuses ignores the first snapshot, then reports new and changed orders', () {
    final first = {'a': OrderStatus.sent};
    expect(diffStatuses(null, first).added, isEmpty);
    final d = diffStatuses(first, {
      'a': OrderStatus.accepted,
      'b': OrderStatus.sent,
    });
    expect(d.added, ['b']);
    expect(d.changed, {'a': OrderStatus.accepted});
  });

  test(
    'groupKitchenOrders: oldest new order first, then in progress, then done',
    () {
      final g = groupKitchenOrders([
        _o('late', OrderStatus.sent, createdMin: 30),
        _o('early', OrderStatus.sent, createdMin: 5),
        _o('ready', OrderStatus.ready, day: 1),
        _o('acc', OrderStatus.accepted),
        _o('gone', OrderStatus.pickedUp),
        _o('no', OrderStatus.rejected),
      ]);
      expect(g.fresh.map((o) => o.id), ['early', 'late']);
      expect(g.active.map((o) => o.id), ['acc', 'ready']);
      expect(g.done.map((o) => o.id), containsAll(['gone', 'no']));
    },
  );

  test('orders of deleted customers still parse (customer_id is null)', () {
    final o = LokmaOrder.fromJson({
      'id': 'o1',
      'number': 7,
      'customer_id': null,
      'customer_name': '',
      'kitchen_id': 'k',
      'for_day': '2026-12-02',
      'fulfilment': 'delivery',
      'delivery_address': '—',
      'note': '',
      'status': 'picked_up',
      'subtotal_agorot': 3000,
      'delivery_fee_agorot': 0,
      'total_agorot': 3000,
      'created_at': '2026-12-02T10:00:00Z',
      'order_items': [],
    });
    expect(o.customerId, isNull);
    expect(o.customerName, isEmpty);
  });
}
