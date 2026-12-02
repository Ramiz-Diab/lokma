import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import '../admin/report_sheet.dart';
import '../orders/review_card.dart';
import 'customer_providers.dart';
import 'menu_widgets.dart';

final _orderProvider = FutureProvider.autoDispose.family<LokmaOrder, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).get(id),
);

/// Live status from Realtime; falls back to the fetched order's status.
final _liveStatusProvider = StreamProvider.autoDispose
    .family<OrderStatus, String>(
      (ref, id) => ref.watch(orderRepositoryProvider).statusStream(id),
    );

final _pickupAddressProvider = FutureProvider.autoDispose
    .family<String?, (String, OrderStatus)>(
      (ref, key) => ref.watch(orderRepositoryProvider).pickupAddress(key.$1),
    );

class MyOrdersTab extends ConsumerWidget {
  const MyOrdersTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(myOrdersProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(myOrdersProvider.future),
      child: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          children: [
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(friendlyError(e, l)),
            ),
          ],
        ),
        data: (orders) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          children: [
            ScreenTitle(l.tabOrders),
            const SizedBox(height: 16),
            if (orders.isEmpty)
              EmptyPanel(text: l.noOrdersYet)
            else
              for (final o in orders)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: SoftCard(
                    radius: 18,
                    onTap: () => context.push('/order/${o.id}'),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 22,
                          backgroundColor: LokmaColors.aiTint,
                          child: Icon(
                            Icons.ramen_dining_outlined,
                            color: LokmaColors.aiInk,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                o.kitchenName ?? '',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                o.items
                                    .map((i) => '${i.qty}× ${i.dishName}')
                                    .join('، '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: LokmaColors.muted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${o.status.label(l)} · ${DateFormat.MMMEd(l.localeName).format(o.forDay)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: o.status.color,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          formatShekels(o.totalAgorot),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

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
      ref.invalidate(_orderProvider(orderId));
      ref.invalidate(myOrdersProvider);
    } catch (e) {
      if (context.mounted) showSnack(context, friendlyError(e, l));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(_orderProvider(orderId));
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
            ref.watch(_liveStatusProvider(orderId)).value ?? fetched.status;
        final o = fetched.copyWithStatus(status);
        final current = _steps.indexOf(status);
        final showAddress =
            o.fulfilment == Fulfilment.pickup &&
            (status == OrderStatus.accepted || status == OrderStatus.ready);
        return Scaffold(
          appBar: AppBar(title: Text(l.orderTitle(o.number))),
          body: RefreshIndicator(
            onRefresh: () => ref.refresh(_orderProvider(orderId).future),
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
                if (showAddress) _AddressCard(orderId: orderId, status: status),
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

class _AddressCard extends ConsumerWidget {
  final String orderId;
  final OrderStatus status;
  const _AddressCard({required this.orderId, required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final addr = ref.watch(_pickupAddressProvider((orderId, status))).value;
    if (addr == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SoftCard(
        child: Row(
          children: [
            const Icon(Icons.location_on_outlined, color: LokmaColors.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.pickupAddress,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(addr),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
