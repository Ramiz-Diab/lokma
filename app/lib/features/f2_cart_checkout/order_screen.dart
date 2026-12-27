import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/report_sheet.dart';
import 'package:lokma/features/orders/review_card.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/widgets/order_status_label.dart';
import 'package:lokma/features/f2_cart_checkout/order_providers.dart';
import 'package:lokma/features/f2_cart_checkout/widgets/address_card.dart';
import 'package:lokma/features/f2_cart_checkout/widgets/order_again.dart';

class OrderScreen extends ConsumerWidget {
  final String orderId;
  const OrderScreen({super.key, required this.orderId});

  static const _steps = [
    OrderStatus.sent,
    OrderStatus.accepted,
    OrderStatus.ready,
    OrderStatus.pickedUp,
  ];

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.cancelOrderConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(l.no),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(l.yes),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await ref
          .read(orderRepositoryProvider)
          .setStatus(orderId, OrderStatus.cancelled);
      ref.invalidate(orderProvider(orderId));
      ref.invalidate(myOrdersProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(orderProvider(orderId));
    return async.when(
      loading: () => Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, _) => Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(friendlyError(e, l))),
      ),
      data: (fetched) {
        final status =
            ref.watch(liveStatusProvider(orderId)).value ?? fetched.status;
        final o = fetched.copyWithStatus(status);
        final current = _steps.indexOf(status);
        final showAddress =
            o.fulfilment == Fulfilment.pickup &&
            (status == OrderStatus.accepted || status == OrderStatus.ready);
        return Scaffold(
          appBar: AppBar(title: Text(l.orderTitle(o.number))),
          body: RefreshIndicator(
            onRefresh: () => ref.refresh(orderProvider(orderId).future),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SoftCard(
                  radius: 18,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        o.kitchenName ?? '',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        l.forDay(
                          DateFormat.MMMEd(l.localeName).format(o.forDay),
                        ),
                        style: const TextStyle(color: LokmaColors.muted),
                      ),
                      const Divider(),
                      ...o.items.map(
                        (i) => Row(
                          children: [
                            Expanded(child: Text('${i.dishName} ×${i.qty}')),
                            Text(formatShekels(i.unitPriceAgorot * i.qty)),
                          ],
                        ),
                      ),
                      if (o.deliveryFeeAgorot > 0)
                        Row(
                          children: [
                            Expanded(child: Text(l.deliveryFeeLine)),
                            Text(formatShekels(o.deliveryFeeAgorot)),
                          ],
                        ),
                      const Divider(),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.totalLine,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            formatShekels(o.totalAgorot),
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                      if (o.note.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.sticky_note_2_outlined,
                              size: 16,
                              color: LokmaColors.muted,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                o.note,
                                style: const TextStyle(
                                  color: LokmaColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (status == OrderStatus.rejected ||
                    status == OrderStatus.cancelled)
                  AiNote(
                    warn: true,
                    text: status == OrderStatus.rejected
                        ? l.orderRejectedInfo
                        : l.status_cancelled,
                  )
                else
                  ..._steps.asMap().entries.map((e) {
                    final done = e.key <= current;
                    return SizedBox(
                      height: 40,
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: done ? LokmaColors.safe : Colors.white,
                              border: Border.all(
                                color: done
                                    ? LokmaColors.safe
                                    : const Color(0xFFC9C9C9),
                                width: 2,
                              ),
                            ),
                            child: done
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 15,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            e.value.label(l),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: e.key == current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: done
                                  ? LokmaColors.ink
                                  : LokmaColors.subtle,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                if (showAddress) AddressCard(orderId: orderId, status: status),
                const SizedBox(height: 12),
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
                      style: const TextStyle(
                        color: LokmaColors.safeInk,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: Text(l.chatWithKitchen),
                  onPressed: () => context.push(
                    '/order/$orderId/chat',
                    extra: o.kitchenName ?? l.chat,
                  ),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.flag_outlined, size: 18),
                  label: Text(l.reportProblem),
                  onPressed: () => ReportSheet.show(context, orderId),
                ),
                if (status == OrderStatus.pickedUp) ...[
                  const SizedBox(height: 12),
                  ReviewCard(orderId: orderId),
                ],
                if (status.isFinal) ...[
                  const SizedBox(height: 12),
                  OrderAgain(order: o),
                ],
                if (status == OrderStatus.sent) ...[
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.close),
                    label: Text(l.cancelOrder),
                    onPressed: () => _cancel(context, ref),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
