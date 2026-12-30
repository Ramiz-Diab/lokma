import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import 'package:lokma/core/format.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';

class CartController extends Notifier<Cart> {
  // One key per cart content. It lives here, not in the cart screen, so leaving
  // the screen and ordering again can't create a duplicate order.
  String? _key;
  Cart? _keyCart;

  /// Keys of orders sent and not yet settled.
  final _open = <String>{};

  @override
  Cart build() {
    // A different account must never inherit someone else's cart.
    ref.watch(sessionProvider.select((s) => s?.user.id));
    _key = null;
    _keyCart = null;
    _open.clear();
    return Cart.empty;
  }

  void add(Kitchen k, DateTime d, Dish dish, int qty, {required int maxQty}) =>
      state = state.add(k, d, dish, qty, maxQty: maxQty);
  void setQty(String dishId, int qty) => state = state.setQty(dishId, qty);
  void removeWhere(bool Function(Dish) test) => state = state.removeWhere(test);
  void clear() => state = Cart.empty;

  /// The idempotency key for ordering the cart as it is now: the same content
  /// keeps its key, any change gets a new one.
  String checkoutKey() {
    final old = _keyCart;
    final same =
        old != null &&
        old.kitchen?.id == state.kitchen?.id &&
        old.day == state.day &&
        mapEquals(old.items, state.items);
    if (_key == null || !same) {
      _key = const Uuid().v4();
      _keyCart = state;
    }
    _open.add(_key!);
    return _key!;
  }

  /// The order sent with [key] went through: takes what was ordered out of the
  /// cart and keeps anything added since. Safe to call twice for one key.
  void orderPlaced(String key, Cart ordered) {
    if (!_open.contains(key)) return;
    orderRejected(key);
    if (state.kitchen?.id != ordered.kitchen?.id || state.day != ordered.day) {
      return;
    }
    var next = state;
    for (final e in ordered.items.entries) {
      next = next.setQty(e.key, next.qtyOf(e.key) - e.value);
    }
    state = next;
  }

  /// The server refused the order: the next attempt needs a fresh key.
  void orderRejected(String key) {
    _open.remove(key);
    if (_key == key) _key = null;
  }

  void replace(Cart cart) => state = cart;
}

final cartProvider = NotifierProvider<CartController, Cart>(CartController.new);

/// Cart icon with a count badge (home header).
class CartButton extends ConsumerWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final n = ref.watch(cartProvider.select((c) => c.count));
    return Badge(
      key: const Key('cartButton'),
      isLabelVisible: n > 0,
      label: Text('$n'),
      backgroundColor: LokmaColors.accent,
      offset: const Offset(-2, 2),
      child: IconButton.filledTonal(
        tooltip: l.cartTitle,
        style: IconButton.styleFrom(
          backgroundColor: const Color(0xFFF4F4F4),
          foregroundColor: LokmaColors.ink,
        ),
        icon: const Icon(Icons.shopping_bag_outlined),
        onPressed: () => context.push('/cart'),
      ),
    );
  }
}

/// "View cart · 3 items · ₪120" bar shown above the bottom of browsing screens.
class CartBar extends ConsumerWidget {
  const CartBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    if (cart.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: FilledButton(
          key: const Key('cartBar'),
          onPressed: () => context.push('/cart'),
          child: Text(
            '${l.viewCart} · ${l.cartItems(cart.count)} · ${formatShekels(cart.subtotalAgorot)}',
          ),
        ),
      ),
    );
  }
}
