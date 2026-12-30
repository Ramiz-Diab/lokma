import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/avoid.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/f2_cart_checkout/widgets/cart_line_row.dart';
import 'package:lokma/features/f2_cart_checkout/widgets/total_row.dart';

/// The cart and checkout: items, AI allergen check, pickup or delivery, note,
/// totals, and one button that places the order on the server.
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  Fulfilment _fulfilment = Fulfilment.pickup;
  final _note = TextEditingController();
  final _address = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _place(Cart cart) async {
    final l = AppLocalizations.of(context);
    if (ref.read(sessionProvider) == null) {
      showSnack(context, l.loginRequired);
      context.push('/login');
      return;
    }
    final fulfilment = cart.kitchen!.delivers ? _fulfilment : Fulfilment.pickup;
    if (fulfilment == Fulfilment.delivery && _address.text.trim().isEmpty) {
      showSnack(context, l.errAddressRequired);
      return;
    }
    // The customer may leave this screen while the order is being sent, so what
    // must happen afterwards can't depend on this widget's ref.
    final container = ProviderScope.containerOf(context, listen: false);
    final cartCtl = ref.read(cartProvider.notifier);
    final key = cartCtl.checkoutKey();
    setState(() => _busy = true);
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .place(
            kitchenId: cart.kitchen!.id,
            day: cart.day!,
            fulfilment: fulfilment,
            items: cart.items,
            idempotencyKey: key,
            note: _note.text.trim(),
            deliveryAddress: fulfilment == Fulfilment.delivery
                ? _address.text.trim()
                : null,
          );
      cartCtl.orderPlaced(key, cart);
      container.invalidate(myOrdersProvider);
      container.invalidate(menuProvider);
      if (!mounted) return;
      showSnack(context, l.orderPlaced);
      context.pushReplacement('/order/${order.id}');
    } catch (e) {
      // The key is kept after every error: the order may have gone through even
      // though the reply was lost, and then a retry returns that same order
      // (FR-208). The server saves no key for an order it refused.
      container.invalidate(menuProvider);
      if (!mounted) return;
      showSnack(context, friendlyError(e, l));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final cart = ref.watch(cartProvider);
    final avoid = ref.watch(avoidProvider);
    if (cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l.cartTitle)),
        body: Padding(
          padding: const EdgeInsets.all(20),
          child: Align(
            alignment: Alignment.topCenter,
            child: EmptyPanel(
              text: l.cartEmpty,
              cta: l.homeAskTitle,
              onCta: () => context.go('/'),
            ),
          ),
        ),
      );
    }
    final k = cart.kitchen!;
    final delivery = k.delivers && _fulfilment == Fulfilment.delivery;
    final fee = delivery ? k.deliveryFeeAgorot : 0;
    final total = cart.subtotalAgorot + fee;
    final flagged = cart.lines.where((x) => !isSafeFor(x.dish, avoid)).toList();
    final hitAllergens = {for (final x in flagged) ...avoidHits(x.dish, avoid)};
    final dayText = DateFormat.MMMEd(l.localeName).format(cart.day!);
    return Scaffold(
      appBar: AppBar(title: Text(l.cartTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            l.cartFrom(k.name, dayText),
            style: const TextStyle(color: LokmaColors.muted, fontSize: 14),
          ),
          const SizedBox(height: 14),
          for (final x in cart.lines) LineRow(line: x),
          const SizedBox(height: 4),
          if (flagged.isNotEmpty)
            AiNote(
              warn: true,
              text: l.cartWarn(
                flagged.map((x) => x.dish.name).join('، '),
                joinAllergens(hitAllergens, l),
              ),
              action: FilledButton(
                key: const Key('cartRemoveFlagged'),
                style: FilledButton.styleFrom(
                  backgroundColor: LokmaColors.warnInk,
                  minimumSize: const Size(0, 40),
                ),
                onPressed: () => ref
                    .read(cartProvider.notifier)
                    .removeWhere((d) => !isSafeFor(d, avoid)),
                child: Text(l.removeIt),
              ),
            )
          else
            AiNote(
              warn: false,
              text: avoid.isEmpty
                  ? l.cartSafeNone
                  : l.cartSafe(joinAllergens(avoid, l)),
            ),
          const SizedBox(height: 18),
          Text(l.howLabel, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (k.delivers)
            SegmentedButton<Fulfilment>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: Fulfilment.pickup,
                  label: Text(l.pickFromKitchen),
                ),
                ButtonSegment(
                  value: Fulfilment.delivery,
                  label: Text(
                    l.kitchenDelivers(formatShekels(k.deliveryFeeAgorot)),
                  ),
                ),
              ],
              selected: {_fulfilment},
              onSelectionChanged: (v) => setState(() => _fulfilment = v.first),
            )
          else
            Text(
              l.noDeliveryPickupOnly,
              style: const TextStyle(color: LokmaColors.muted),
            ),
          if (delivery) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _address,
              maxLength: 300,
              decoration: InputDecoration(labelText: l.deliveryAddressLabel),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: 300,
            decoration: InputDecoration(
              labelText: l.noteLabel,
              hintText: l.noteHint,
            ),
          ),
          const Divider(height: 24),
          TotalRow(l.subtotalLine, formatShekels(cart.subtotalAgorot)),
          if (delivery) TotalRow(l.deliveryFeeLine, formatShekels(fee)),
          const SizedBox(height: 4),
          TotalRow(l.totalLine, formatShekels(total), bold: true),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 18,
                color: LokmaColors.safe,
              ),
              const SizedBox(width: 6),
              Text(
                l.payOnPickup,
                style: const TextStyle(color: LokmaColors.safeInk),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: BusyButton(
            key: const Key('placeOrder'),
            label: l.orderCta(formatShekels(total)),
            busy: _busy,
            onPressed: () => _place(cart),
          ),
        ),
      ),
    );
  }
}
