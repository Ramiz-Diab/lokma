import 'package:cloud_firestore/cloud_firestore.dart';

import '../core/backend.dart';
import 'models.dart';

enum OrderStatus {
  sent,
  accepted,
  rejected,
  ready,
  pickedUp('picked_up'),
  cancelled;

  final String? _db;
  const OrderStatus([this._db]);
  String get db => _db ?? name;
  static OrderStatus fromDb(String s) => values.firstWhere((x) => x.db == s);

  bool get isFinal => this == rejected || this == pickedUp || this == cancelled;
}

enum Fulfilment { pickup, delivery }

class OrderItem {
  final String dishId;
  final String dishName;
  final int qty;
  final int unitPriceAgorot;

  const OrderItem({
    required this.dishId,
    required this.dishName,
    required this.qty,
    required this.unitPriceAgorot,
  });

  factory OrderItem.fromJson(Map<String, dynamic> j) => OrderItem(
    dishId: j['dish_id'] as String,
    dishName: j['dish_name'] as String,
    qty: (j['qty'] as num).toInt(),
    unitPriceAgorot: (j['unit_price_agorot'] as num).toInt(),
  );
}

class LokmaOrder {
  final String id;
  final int number;

  /// Null once the customer deleted their account (the order record is kept).
  final String? customerId;
  final String customerName;
  final String kitchenId;
  final String? kitchenName;
  final DateTime forDay;
  final Fulfilment fulfilment;
  final String? deliveryAddress;
  final String note;
  final OrderStatus status;
  final int subtotalAgorot;
  final int deliveryFeeAgorot;
  final int totalAgorot;
  final DateTime createdAt;
  final List<OrderItem> items;

  const LokmaOrder({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    required this.kitchenId,
    required this.kitchenName,
    required this.forDay,
    required this.fulfilment,
    required this.deliveryAddress,
    required this.note,
    required this.status,
    required this.subtotalAgorot,
    required this.deliveryFeeAgorot,
    required this.totalAgorot,
    required this.createdAt,
    required this.items,
  });

  factory LokmaOrder.fromJson(Map<String, dynamic> j) => LokmaOrder(
    id: j['id'] as String,
    number: (j['number'] as num).toInt(),
    customerId: j['customer_id'] as String?,
    customerName: (j['customer_name'] as String?) ?? '',
    kitchenId: j['kitchen_id'] as String,
    kitchenName:
        j['kitchen_name'] as String? ??
        (j['kitchens'] as Map<String, dynamic>?)?['name'] as String?,
    forDay: DateTime.parse(j['for_day'] as String),
    fulfilment: Fulfilment.values.byName(j['fulfilment'] as String),
    deliveryAddress: j['delivery_address'] as String?,
    note: (j['note'] as String?) ?? '',
    status: OrderStatus.fromDb(j['status'] as String),
    subtotalAgorot: (j['subtotal_agorot'] as num).toInt(),
    deliveryFeeAgorot: (j['delivery_fee_agorot'] as num).toInt(),
    totalAgorot: (j['total_agorot'] as num).toInt(),
    createdAt: j['created_at'] == null
        ? DateTime.now()
        : DateTime.parse(j['created_at'] as String),
    items: ((j['items'] ?? j['order_items']) as List? ?? const [])
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );

  LokmaOrder copyWithStatus(OrderStatus s) => LokmaOrder(
    id: id,
    number: number,
    customerId: customerId,
    customerName: customerName,
    kitchenId: kitchenId,
    kitchenName: kitchenName,
    forDay: forDay,
    fulfilment: fulfilment,
    deliveryAddress: deliveryAddress,
    note: note,
    status: s,
    subtotalAgorot: subtotalAgorot,
    deliveryFeeAgorot: deliveryFeeAgorot,
    totalAgorot: totalAgorot,
    createdAt: createdAt,
    items: items,
  );
}

/// A dish as the customer sees it on the menu: with its kitchen.
class MenuItem {
  final Dish dish;
  final Kitchen kitchen;
  const MenuItem(this.dish, this.kitchen);
}

/// The public menu, kitchens and dishes, read straight from Firestore.
/// The rules only let anyone see approved kitchens and orderable dishes
/// (`is_public`: active, allergens confirmed, kitchen approved).
class CatalogRepository {
  final Backend _b;
  CatalogRepository(this._b);

  /// Approved kitchens by id (missing or hidden ones are left out).
  Future<Map<String, Kitchen>> _kitchens(Iterable<String> ids) async {
    final all = ids.toSet().toList();
    final out = <String, Kitchen>{};
    for (var i = 0; i < all.length; i += 30) {
      final snap = await _b.db
          .collection('kitchens')
          .where('status', isEqualTo: 'approved')
          .where(FieldPath.documentId, whereIn: all.skip(i).take(30).toList())
          .get();
      for (final d in snap.docs) {
        out[d.id] = Kitchen.fromJson(docJson(d));
      }
    }
    return out;
  }

  /// Orderable dishes with portions published for [day] (sold-out ones included, sorted last).
  Future<List<MenuItem>> menuFor(DateTime day) async {
    final snap = await _b.db
        .collection('dishes')
        .where('is_public', isEqualTo: true)
        .where('open_days', arrayContains: dbDate(day))
        .get();
    final dishes = snap.docs.map((d) => Dish.fromJson(docJson(d))).toList();
    final kitchens = await _kitchens(dishes.map((d) => d.kitchenId));
    final items = [
      for (final d in dishes)
        if (kitchens[d.kitchenId] != null) MenuItem(d, kitchens[d.kitchenId]!),
    ];
    items.sort((a, b) {
      final la = a.dish.dayOf(day)?.portionsLeft ?? 0;
      final lb = b.dish.dayOf(day)?.portionsLeft ?? 0;
      if ((la == 0) != (lb == 0)) return la == 0 ? 1 : -1;
      return b.kitchen.ratingAvg.compareTo(a.kitchen.ratingAvg);
    });
    return items;
  }

  /// One kitchen's public details (null if it isn't visible to this user).
  Future<Kitchen?> kitchen(String id) async {
    try {
      final snap = await _b.db.doc('kitchens/$id').get();
      return snap.exists ? Kitchen.fromJson(docJson(snap)) : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  /// One dish with its kitchen and the next 7 days of portions.
  Future<MenuItem?> dish(String dishId) async {
    final DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _b.db.doc('dishes/$dishId').get();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
    if (!snap.exists) return null;
    final d = Dish.fromJson(docJson(snap));
    final k = await kitchen(d.kitchenId);
    if (k == null) return null;
    final today = todayLocal();
    return MenuItem(d.withDays(d.days.where((x) => !x.day.isBefore(today))), k);
  }
}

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
