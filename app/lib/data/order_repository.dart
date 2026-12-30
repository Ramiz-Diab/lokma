import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lokma/core/backend.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

class OrderRepository {
  final Backend _b;
  OrderRepository(this._b);

  CollectionReference<Map<String, dynamic>> get _orders =>
      _b.db.collection('orders');

  /// Places an order atomically on the server. Reusing [idempotencyKey] on retry
  /// returns the same order instead of creating a duplicate.
  Future<LokmaOrder> place({
    required String kitchenId,
    required DateTime day,
    required Fulfilment fulfilment,
    required Map<String, int> items,
    required String idempotencyKey,
    String note = '',
    String? deliveryAddress,
  }) async {
    final row = await _b.call('placeOrder', {
      'kitchen_id': kitchenId,
      'for_day': dbDate(day),
      'fulfilment': fulfilment.name,
      'items': [
        for (final e in items.entries) {'dish_id': e.key, 'qty': e.value},
      ],
      'idempotency_key': idempotencyKey,
      'note': note,
      'delivery_address': deliveryAddress,
    });
    return LokmaOrder.fromJson(row as Map<String, dynamic>);
  }

  Future<LokmaOrder> get(String id) async =>
      LokmaOrder.fromJson(docJson(await _orders.doc(id).get()));

  Future<List<LokmaOrder>> mine() async {
    final uid = _b.uid;
    if (uid == null) return const [];
    final snap = await _orders
        .where('customer_id', isEqualTo: uid)
        .orderBy('created_at', descending: true)
        .limit(50)
        .get();
    return snap.docs.map((d) => LokmaOrder.fromJson(docJson(d))).toList();
  }

  /// Live status updates for one order.
  Stream<OrderStatus> statusStream(String id) => _orders
      .doc(id)
      .snapshots()
      .where((s) => s.exists)
      .map((s) => OrderStatus.fromDb(s.get('status') as String));

  /// The kitchen's recent and still-open orders, newest first.
  Future<List<LokmaOrder>> forKitchen(String kitchenId) async {
    final since = todayLocal().subtract(const Duration(days: 1));
    final snap = await _orders
        .where('kitchen_id', isEqualTo: kitchenId)
        .orderBy('created_at', descending: true)
        .limit(100)
        .get();
    return snap.docs
        .map((d) => LokmaOrder.fromJson(docJson(d)))
        .where((o) => !o.forDay.isBefore(since) || !o.status.isFinal)
        .toList();
  }

  /// Live id → status for a kitchen's orders.
  Stream<Map<String, OrderStatus>> kitchenStatuses(String kitchenId) =>
      _statuses(_orders.where('kitchen_id', isEqualTo: kitchenId));

  /// Live id → status for the signed-in customer's orders.
  Stream<Map<String, OrderStatus>> customerStatuses(String customerId) =>
      _statuses(_orders.where('customer_id', isEqualTo: customerId));

  Stream<Map<String, OrderStatus>> _statuses(Query<Map<String, dynamic>> q) =>
      q.snapshots().map(
        (s) => {
          for (final d in s.docs)
            d.id: OrderStatus.fromDb(d.get('status') as String),
        },
      );

  Future<void> setStatus(String id, OrderStatus to) async {
    await _b.call('setOrderStatus', {'order_id': id, 'to': to.db});
  }

  Future<String?> pickupAddress(String id) async {
    final r = await _b.call('getPickupAddress', {'order_id': id});
    return (r as Map<String, dynamic>)['address'] as String?;
  }
}
