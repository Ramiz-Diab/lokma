import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';

/// One portion from a menu card. Your own kitchen's dishes can't be ordered.
Future<void> quickAdd(
  BuildContext context,
  WidgetRef ref,
  MenuItem m,
  DateTime day,
) async {
  final l = AppLocalizations.of(context);
  final uid = ref.read(sessionProvider)?.user.id;
  if (uid != null && uid == m.kitchen.ownerId) {
    showSnack(context, l.errOwnKitchen);
    return;
  }
  final left = m.dish.dayOf(day)?.portionsLeft ?? 0;
  if (left <= 0) return;
  await addToCart(
    context,
    ref,
    kitchen: m.kitchen,
    day: day,
    dish: m.dish,
    qty: 1,
    maxQty: left,
  );
}

/// Adds a dish to the cart, asking first if the cart holds another kitchen or
/// day. Returns true when the dish was added.
Future<bool> addToCart(
  BuildContext context,
  WidgetRef ref, {
  required Kitchen kitchen,
  required DateTime day,
  required Dish dish,
  required int qty,
  required int maxQty,
}) async {
  final l = AppLocalizations.of(context);
  final cart = ref.read(cartProvider);
  if (cart.conflictWith(kitchen, day) != CartConflict.none) {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.newCartTitle),
        content: Text(l.newCartBody(cart.kitchen!.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.newCartYes),
          ),
        ],
      ),
    );
    if (yes != true) return false;
  } else if (cart.qtyOf(dish.id) == 0 && cart.lines.length >= Cart.maxLines) {
    if (context.mounted) showSnack(context, l.cartFull);
    return false;
  }
  ref.read(cartProvider.notifier).add(kitchen, day, dish, qty, maxQty: maxQty);
  if (context.mounted) showSnack(context, l.addedToCart(dish.name));
  return true;
}
