import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/cart.dart';
import '../../data/models.dart';
import '../../l10n/app_localizations.dart';

class CartController extends Notifier<Cart> {
  @override
  Cart build() {
    // A different account must never inherit someone else's cart.
    ref.watch(sessionProvider.select((s) => s?.user.id));
    return Cart.empty;
  }

  void add(Kitchen k, DateTime d, Dish dish, int qty, {required int maxQty}) =>
      state = state.add(k, d, dish, qty, maxQty: maxQty);
  void setQty(String dishId, int qty) => state = state.setQty(dishId, qty);
  void removeWhere(bool Function(Dish) test) => state = state.removeWhere(test);
  void clear() => state = Cart.empty;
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
