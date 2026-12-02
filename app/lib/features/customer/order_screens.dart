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
        data: (orders) => orders.isEmpty
            ? ListView(
                children: [
                  const SizedBox(height: 120),
                  Center(
                    child: Text(
                      l.noOrdersYet,
                      style: const TextStyle(
                        fontSize: 16,
                        color: LokmaColors.muted,
                      ),
                    ),
                  ),
                ],
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    l.tabOrders,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...orders.map(
                    (o) => Card(
                      child: ListTile(
                        title: Text(
                          '${o.kitchenName ?? ''} · ${o.items.map((i) => '${i.dishName} ×${i.qty}').join('، ')}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${o.status.label(l)} · ${DateFormat.MMMEd(l.localeName).format(o.forDay)}',
                          style: TextStyle(color: o.status.color),
                        ),
                        trailing: Text(
                          formatShekels(o.totalAgorot),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        onTap: () => context.push('/order/${o.id}'),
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
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        if (o.note.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '📝 ${o.note}',
                            style: const TextStyle(color: LokmaColors.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (status == OrderStatus.rejected ||
                    status == OrderStatus.cancelled)
                  Card(
                    color: const Color(0xFFFFE5E0),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        status == OrderStatus.rejected
                            ? l.orderRejectedInfo
                            : l.status_cancelled,
                      ),
                    ),
                  )
                else
                  ..._steps.asMap().entries.map((e) {
                    final done = e.key <= current;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: done
                                ? LokmaColors.olive
                                : const Color(0xFFE5DDD3),
                            child: Icon(
                              done ? Icons.check : Icons.circle_outlined,
                              size: 16,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            e.value.label(l),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: e.key == current
                                  ? FontWeight.w800
                                  : FontWeight.w400,
                              color: done ? LokmaColors.ink : LokmaColors.muted,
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
                      color: LokmaColors.olive,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      l.payOnPickup,
                      style: const TextStyle(color: LokmaColors.olive),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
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
    return Card(
      child: ListTile(
        leading: const Icon(Icons.location_on, color: LokmaColors.terracotta),
        title: Text(l.pickupAddress),
        subtitle: Text(addr),
      ),
    );
  }
}
