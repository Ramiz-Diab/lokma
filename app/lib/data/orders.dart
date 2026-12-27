import 'package:lokma/data/models.dart';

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
