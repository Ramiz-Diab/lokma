import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/menu/menu_providers.dart';

/// "Order again" (FR-21, US-10): fills the cart with today's available dishes
/// from this order. Disabled, with the reason, when the kitchen isn't open.
class OrderAgain extends ConsumerStatefulWidget {
  final LokmaOrder order;
  const OrderAgain({super.key, required this.order});

  @override
  ConsumerState<OrderAgain> createState() => _OrderAgainState();
}

class _OrderAgainState extends ConsumerState<OrderAgain> {
  bool _busy = false;

  Future<void> _run() async {
    final l = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final catalog = ref.read(catalogRepositoryProvider);
      final found = await Future.wait(
        widget.order.items.map((i) => catalog.dish(i.dishId)),
      );
      final plan = planReorder(widget.order.items, {
        for (final m in found.nonNulls) m.dish.id: m,
      }, todayLocal());
      if (!mounted) return;
      if (plan.cart.isEmpty) {
        showSnack(context, l.reorderNothing);
        return;
      }
      final cart = ref.read(cartProvider);
      if (!cart.isEmpty) {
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
        if (yes != true || !mounted) return;
      }
      ref.read(cartProvider.notifier).replace(plan.cart);
      if (plan.unavailable.isNotEmpty) {
        showSnack(context, l.reorderUnavailable(plan.unavailable.join('، ')));
      }
      context.push('/cart');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final kitchen = ref.watch(kitchenProvider(widget.order.kitchenId));
    final open = kitchen.value?.status == KitchenStatus.approved;
    final uid = ref.watch(sessionProvider)?.user.id;
    final own = uid != null && uid == kitchen.value?.ownerId;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          key: const Key('orderAgain'),
          icon: _busy
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.replay),
          label: Text(l.orderAgain),
          onPressed: open && !own && !_busy ? _run : null,
        ),
        if (kitchen.hasValue && !open)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l.kitchenNotTakingOrders,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
            ),
          ),
      ],
    );
  }
}
