import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../core/avoid.dart';
import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/cart.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import 'cart_provider.dart';
import 'customer_providers.dart';
import 'menu_widgets.dart';

/// The cart and checkout: items, AI allergen check, pickup or delivery, note,
/// totals, and one button that places the order on the server.
class CartScreen extends ConsumerStatefulWidget {
  const CartScreen({super.key});

  @override
  ConsumerState<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends ConsumerState<CartScreen> {
  // One key per cart content: a network retry can't create a duplicate order,
  // and any change to the cart makes a fresh attempt.
  String _idempotencyKey = const Uuid().v4();
  Map<String, int>? _keyFor;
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

  String _keyForCart(Cart cart) {
    final items = cart.items;
    final same =
        _keyFor != null &&
        _keyFor!.length == items.length &&
        items.entries.every((e) => _keyFor![e.key] == e.value);
    if (!same) {
      _idempotencyKey = const Uuid().v4();
      _keyFor = items;
    }
    return _idempotencyKey;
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
    setState(() => _busy = true);
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .place(
            kitchenId: cart.kitchen!.id,
            day: cart.day!,
            fulfilment: fulfilment,
            items: cart.items,
            idempotencyKey: _keyForCart(cart),
            note: _note.text.trim(),
            deliveryAddress: fulfilment == Fulfilment.delivery
                ? _address.text.trim()
                : null,
          );
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(myOrdersProvider);
      ref.invalidate(menuProvider);
      if (!mounted) return;
      showSnack(context, l.orderPlaced);
      context.pushReplacement('/order/${order.id}');
    } catch (e) {
      if (!mounted) return;
      // A definite rejection (e.g. sold out) ends this attempt; a network error
      // keeps the key so a retry returns the same order if it went through.
      if (!isNetworkError(e)) _keyFor = null;
      showSnack(context, friendlyError(e, l));
      ref.invalidate(menuProvider);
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
          for (final x in cart.lines) _LineRow(line: x),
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
          _TotalRow(l.subtotalLine, formatShekels(cart.subtotalAgorot)),
          if (delivery) _TotalRow(l.deliveryFeeLine, formatShekels(fee)),
          const SizedBox(height: 4),
          _TotalRow(l.totalLine, formatShekels(total), bold: true),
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

class _LineRow extends ConsumerWidget {
  final CartLine line;
  const _LineRow({required this.line});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final d = line.dish;
    final flag = avoidFlag(d, ref.watch(avoidProvider), l);
    final cart = ref.read(cartProvider.notifier);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          DishImage(path: d.photoPath, width: 60, height: 60, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  formatShekels(d.priceAgorot),
                  style: const TextStyle(
                    fontSize: 12,
                    color: LokmaColors.muted,
                  ),
                ),
                if (flag != null) FlagLine(text: flag.text, warn: flag.warn),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatShekels(line.lineAgorot),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: LokmaColors.line),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: l.oneLess,
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        line.qty == 1 ? Icons.delete_outline : Icons.remove,
                        size: 18,
                      ),
                      onPressed: () => cart.setQty(d.id, line.qty - 1),
                    ),
                    Text(
                      '${line.qty}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      tooltip: l.oneMore,
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: line.qty < line.maxQty
                          ? () => cart.setQty(d.id, line.qty + 1)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _TotalRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: bold ? 18 : 14,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      color: bold ? LokmaColors.ink : LokmaColors.muted,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}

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
