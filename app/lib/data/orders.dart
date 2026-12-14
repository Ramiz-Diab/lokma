import 'package:supabase_flutter/supabase_flutter.dart';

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
    qty: j['qty'] as int,
    unitPriceAgorot: j['unit_price_agorot'] as int,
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
    kitchenName: (j['kitchens'] as Map<String, dynamic>?)?['name'] as String?,
    forDay: DateTime.parse(j['for_day'] as String),
    fulfilment: Fulfilment.values.byName(j['fulfilment'] as String),
    deliveryAddress: j['delivery_address'] as String?,
    note: (j['note'] as String?) ?? '',
    status: OrderStatus.fromDb(j['status'] as String),
    subtotalAgorot: j['subtotal_agorot'] as int,
    deliveryFeeAgorot: j['delivery_fee_agorot'] as int,
    totalAgorot: j['total_agorot'] as int,
    createdAt: DateTime.parse(j['created_at'] as String),
    items: ((j['order_items'] as List?) ?? const [])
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

const _kitchenCols =
    'id,owner_id,name,bio,town,delivers,delivery_fee_agorot,status,rating_avg,rating_count,photo_path,approx_lat,approx_lng';

class CatalogRepository {
  final SupabaseClient _db;
  CatalogRepository(this._db);

  /// Orderable dishes with portions published for [day] (sold-out ones included, sorted last).
  Future<List<MenuItem>> menuFor(DateTime day) async {
    final rows = await _db
        .from('dishes')
        .select('*, kitchens!inner($_kitchenCols), dish_days!inner(*)')
        .eq('is_active', true)
        .not('allergens_confirmed_at', 'is', null)
        .eq('kitchens.status', 'approved')
        .eq('dish_days.day', dbDate(day))
        .gt('dish_days.portions_total', 0);
    final items = rows
        .map(
          (r) => MenuItem(
            Dish.fromJson(r),
            Kitchen.fromJson(r['kitchens'] as Map<String, dynamic>),
          ),
        )
        .toList();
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
    final row = await _db
        .from('kitchens')
        .select(_kitchenCols)
        .eq('id', id)
        .maybeSingle();
    return row == null ? null : Kitchen.fromJson(row);
  }

  /// One dish with its kitchen and the next 7 days of portions.
  Future<MenuItem?> dish(String dishId) async {
    final row = await _db
        .from('dishes')
        .select('*, kitchens!inner($_kitchenCols), dish_days(*)')
        .eq('id', dishId)
        .gte('dish_days.day', dbDate(todayLocal()))
        .maybeSingle();
    if (row == null) return null;
    return MenuItem(
      Dish.fromJson(row),
      Kitchen.fromJson(row['kitchens'] as Map<String, dynamic>),
    );
  }
}

class OrderRepository {
  final SupabaseClient _db;
  OrderRepository(this._db);

  static const _select = '*, order_items(*), kitchens(name)';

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
    final row = await _db.rpc(
      'place_order',
      params: {
        'p_kitchen_id': kitchenId,
        'p_for_day': dbDate(day),
        'p_fulfilment': fulfilment.name,
        'p_items': [
          for (final e in items.entries) {'dish_id': e.key, 'qty': e.value},
        ],
        'p_idempotency_key': idempotencyKey,
        'p_note': note,
        'p_delivery_address': deliveryAddress,
      },
    );
    return get((row as Map<String, dynamic>)['id'] as String);
  }

  Future<LokmaOrder> get(String id) async {
    final row = await _db.from('orders').select(_select).eq('id', id).single();
    return LokmaOrder.fromJson(row);
  }

  Future<List<LokmaOrder>> mine() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) return const [];
    final rows = await _db
        .from('orders')
        .select(_select)
        .eq('customer_id', uid)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(LokmaOrder.fromJson).toList();
  }

  /// Live status updates for one order (Supabase Realtime).
  Stream<OrderStatus> statusStream(String id) => _db
      .from('orders')
      .stream(primaryKey: ['id'])
      .eq('id', id)
      .where((rows) => rows.isNotEmpty)
      .map((rows) => OrderStatus.fromDb(rows.first['status'] as String));

  /// The kitchen's recent and still-open orders, newest first.
  Future<List<LokmaOrder>> forKitchen(String kitchenId) async {
    final since = dbDate(todayLocal().subtract(const Duration(days: 1)));
    final rows = await _db
        .from('orders')
        .select(_select)
        .eq('kitchen_id', kitchenId)
        .or('for_day.gte.$since,status.in.(sent,accepted,ready)')
        .order('created_at', ascending: false)
        .limit(100);
    return rows.map(LokmaOrder.fromJson).toList();
  }

  /// Raw realtime rows (id + status) for a kitchen's orders.
  Stream<Map<String, OrderStatus>> kitchenStatuses(String kitchenId) =>
      _statuses(
        _db
            .from('orders')
            .stream(primaryKey: ['id'])
            .eq('kitchen_id', kitchenId),
      );

  /// Raw realtime rows (id + status) for the signed-in customer's orders.
  Stream<Map<String, OrderStatus>> customerStatuses(String customerId) =>
      _statuses(
        _db
            .from('orders')
            .stream(primaryKey: ['id'])
            .eq('customer_id', customerId),
      );

  Stream<Map<String, OrderStatus>> _statuses(
    Stream<List<Map<String, dynamic>>> s,
  ) => s.map(
    (rows) => {
      for (final r in rows)
        r['id'] as String: OrderStatus.fromDb(r['status'] as String),
    },
  );

  Future<void> setStatus(String id, OrderStatus to) async {
    await _db.rpc(
      'set_order_status',
      params: {'p_order_id': id, 'p_to': to.db},
    );
  }

  Future<String?> pickupAddress(String id) async {
    final r = await _db.rpc('get_pickup_address', params: {'p_order_id': id});
    return r as String?;
  }
}
