import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

/// One dish in the cart. [maxQty] is the portions left when it was added;
/// the server re-checks at checkout, so this only stops obvious overselling.
class CartLine {
  final Dish dish;
  final int qty;
  final int maxQty;
  const CartLine({required this.dish, required this.qty, required this.maxQty});

  int get lineAgorot => dish.priceAgorot * qty;
  CartLine withQty(int q) => CartLine(dish: dish, qty: q, maxQty: maxQty);
}

/// Why a dish can't go into the current cart.
enum CartConflict { none, otherKitchen, otherDay }

/// The shopping cart. One order = one kitchen and one day (that is how the
/// server places orders), so the cart holds dishes from a single kitchen for a
/// single day. Immutable: every change returns a new cart.
class Cart {
  final Kitchen? kitchen;
  final DateTime? day;
  final List<CartLine> lines;

  /// Server limit on lines per order.
  static const maxLines = 20;

  const Cart({this.kitchen, this.day, this.lines = const []});
  static const empty = Cart();

  bool get isEmpty => lines.isEmpty;
  int get count => lines.fold(0, (s, x) => s + x.qty);
  int get subtotalAgorot => lines.fold(0, (s, x) => s + x.lineAgorot);
  int qtyOf(String dishId) =>
      lines.where((x) => x.dish.id == dishId).firstOrNull?.qty ?? 0;

  CartConflict conflictWith(Kitchen k, DateTime d) {
    if (isEmpty) return CartConflict.none;
    if (kitchen!.id != k.id) return CartConflict.otherKitchen;
    if (!_sameDay(day!, d)) return CartConflict.otherDay;
    return CartConflict.none;
  }

  /// Adds [qty] of [dish]; quantities are capped at [maxQty]. If the dish is
  /// from another kitchen or day, the old cart is replaced (ask first).
  Cart add(Kitchen k, DateTime d, Dish dish, int qty, {required int maxQty}) {
    final base = conflictWith(k, d) == CartConflict.none ? this : Cart.empty;
    final existing = base.qtyOf(dish.id);
    final q = (existing + qty).clamp(0, maxQty);
    if (q <= 0) return base;
    final next = [
      for (final x in base.lines)
        if (x.dish.id == dish.id)
          CartLine(dish: dish, qty: q, maxQty: maxQty)
        else
          x,
    ];
    if (existing == 0) {
      if (next.length >= maxLines) return base;
      next.add(CartLine(dish: dish, qty: q, maxQty: maxQty));
    }
    return Cart(kitchen: k, day: DateTime(d.year, d.month, d.day), lines: next);
  }

  /// Sets a line's quantity (0 removes it). Emptying the cart forgets the kitchen.
  Cart setQty(String dishId, int qty) {
    final next = <CartLine>[];
    for (final x in lines) {
      if (x.dish.id != dishId) {
        next.add(x);
      } else if (qty > 0) {
        next.add(x.withQty(qty.clamp(1, x.maxQty)));
      }
    }
    return next.isEmpty
        ? Cart.empty
        : Cart(kitchen: kitchen, day: day, lines: next);
  }

  Cart removeWhere(bool Function(Dish) test) {
    final next = lines.where((x) => !test(x.dish)).toList();
    return next.isEmpty
        ? Cart.empty
        : Cart(kitchen: kitchen, day: day, lines: next);
  }

  /// dish_id → qty, as place_order expects.
  Map<String, int> get items => {for (final x in lines) x.dish.id: x.qty};
}

/// What "order again" puts in the cart (PRD FR-21, US-10).
class ReorderPlan {
  final Cart cart;

  /// Names of the dishes that can't be ordered on that day.
  final List<String> unavailable;
  const ReorderPlan(this.cart, this.unavailable);
}

/// Rebuilds a past order for [day]. [current] holds each dish as it is now,
/// by id (missing = deleted or hidden). A dish goes in only if its kitchen is
/// approved and it has portions left that day; quantities are capped at what
/// is left.
ReorderPlan planReorder(
  List<OrderItem> items,
  Map<String, MenuItem> current,
  DateTime day,
) {
  var cart = Cart.empty;
  final unavailable = <String>[];
  for (final i in items) {
    final m = current[i.dishId];
    final left = m?.dish.dayOf(day)?.portionsLeft ?? 0;
    final ok =
        m != null &&
        m.kitchen.status == KitchenStatus.approved &&
        m.dish.isActive &&
        m.dish.allergensConfirmed &&
        left > 0;
    if (!ok) {
      unavailable.add(i.dishName);
      continue;
    }
    cart = cart.add(m.kitchen, day, m.dish, i.qty, maxQty: left);
  }
  return ReorderPlan(cart, unavailable);
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
