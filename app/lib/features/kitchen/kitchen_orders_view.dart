import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import '../admin/report_sheet.dart';
import '../customer/customer_providers.dart';
import '../customer/menu_widgets.dart';
import 'kitchen_providers.dart';

/// Groups orders for the cook: new first, then in progress, then done.
({List<LokmaOrder> fresh, List<LokmaOrder> active, List<LokmaOrder> done})
groupKitchenOrders(List<LokmaOrder> orders) {
  final fresh = orders.where((o) => o.status == OrderStatus.sent).toList()
    ..sort(
      (a, b) => a.createdAt.compareTo(b.createdAt),
    ); // oldest waiting first
  final active =
      orders
          .where(
            (o) =>
                o.status == OrderStatus.accepted ||
                o.status == OrderStatus.ready,
          )
          .toList()
        ..sort((a, b) => a.forDay.compareTo(b.forDay));
  final done = orders.where((o) => o.status.isFinal).toList();
  return (fresh: fresh, active: active, done: done);
}

class KitchenOrdersView extends ConsumerWidget {
  const KitchenOrdersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(kitchenOrdersProvider);
    return RefreshIndicator(
      onRefresh: () => ref.refresh(kitchenOrdersProvider.future),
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
        data: (orders) {
          if (orders.isEmpty) {
            return ListView(
              children: [
                const SizedBox(height: 100),
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l.noKitchenOrders,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: LokmaColors.muted),
                  ),
                ),
              ],
            );
          }
          final g = groupKitchenOrders(orders);
          final today = todayLocal();
          final todayLive = orders.where(
            (o) =>
                o.forDay == today &&
                o.status != OrderStatus.rejected &&
                o.status != OrderStatus.cancelled,
          );
          final income = todayLive.fold<int>(0, (s, o) => s + o.totalAgorot);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  _Stat(label: l.ordersToday, value: '${todayLive.length}'),
                  const SizedBox(width: 10),
                  _Stat(label: l.expectedIncome, value: formatShekels(income)),
                ],
              ),
              if (g.fresh.isNotEmpty) ...[
                _Header(
                  '${l.newOrders} (${g.fresh.length})',
                  color: LokmaColors.terracotta,
                ),
                ...g.fresh.map((o) => _KitchenOrderCard(order: o)),
              ],
              if (g.active.isNotEmpty) ...[
                _Header('${l.inProgress} (${g.active.length})'),
                ...g.active.map((o) => _KitchenOrderCard(order: o)),
              ],
              if (g.done.isNotEmpty) ...[
                _Header(l.doneOrders, color: LokmaColors.muted),
                ...g.done.take(20).map((o) => _KitchenOrderCard(order: o)),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String text;
  final Color color;
  const _Header(this.text, {this.color = LokmaColors.ink});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 6),
    child: Text(
      text,
      style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color),
    ),
  );
}

class _Stat extends StatelessWidget {
  final String label, value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFECECEC)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
          ),
        ],
      ),
    ),
  );
}

class _KitchenOrderCard extends ConsumerStatefulWidget {
  final LokmaOrder order;
  const _KitchenOrderCard({required this.order});

  @override
  ConsumerState<_KitchenOrderCard> createState() => _KitchenOrderCardState();
}

class _KitchenOrderCardState extends ConsumerState<_KitchenOrderCard> {
  bool _busy = false;

  Future<void> _move(OrderStatus to, {String? confirm}) async {
    final l = AppLocalizations.of(context);
    if (confirm != null) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(confirm),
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
    }
    setState(() => _busy = true);
    try {
      await ref.read(orderRepositoryProvider).setStatus(widget.order.id, to);
      ref.invalidate(kitchenOrdersProvider);
      ref.invalidate(myDishesProvider); // portions may have been restored
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e, l));
      ref.invalidate(kitchenOrdersProvider);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final o = widget.order;
    final dayText = o.forDay == todayLocal()
        ? l.today
        : DateFormat.MMMEd(l.localeName).format(o.forDay);

    Widget actions = switch (o.status) {
      OrderStatus.sent => Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _busy
                  ? null
                  : () =>
                        _move(OrderStatus.rejected, confirm: l.declineConfirm),
              child: Text(l.decline),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: _busy ? null : () => _move(OrderStatus.accepted),
              child: Text(l.accept),
            ),
          ),
        ],
      ),
      OrderStatus.accepted => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _busy ? null : () => _move(OrderStatus.ready),
          child: Text(l.markReady),
        ),
      ),
      OrderStatus.ready => Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _busy
                  ? null
                  : () =>
                        _move(OrderStatus.cancelled, confirm: l.noShowConfirm),
              child: Text(l.noShow),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: FilledButton(
              style: FilledButton.styleFrom(backgroundColor: LokmaColors.olive),
              onPressed: _busy ? null : () => _move(OrderStatus.pickedUp),
              child: Text(l.markPickedUp),
            ),
          ),
        ],
      ),
      _ => Text(
        o.status.label(l),
        style: TextStyle(color: o.status.color, fontWeight: FontWeight.w700),
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '#${o.number} · ${o.customerName.isEmpty ? '—' : o.customerName}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  formatShekels(o.totalAgorot),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                IconButton(
                  tooltip: l.chatWithCustomer,
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () => context.push(
                    '/order/${o.id}/chat',
                    extra: o.customerName.isEmpty ? l.chat : o.customerName,
                  ),
                ),
                IconButton(
                  tooltip: l.reportProblem,
                  icon: const Icon(Icons.flag_outlined),
                  onPressed: () => ReportSheet.show(context, o.id),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ...o.items.map((i) => Text('• ${i.dishName} ×${i.qty}')),
            const SizedBox(height: 4),
            Text(
              '$dayText · ${o.fulfilment == Fulfilment.delivery ? l.deliveryTo(o.deliveryAddress ?? '') : l.pickupOrder}',
              style: const TextStyle(fontSize: 12, color: LokmaColors.muted),
            ),
            if (o.note.isNotEmpty)
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: LokmaColors.aiTintSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  o.note,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: LokmaColors.aiInk,
                  ),
                ),
              ),
            const SizedBox(height: 10),
            actions,
          ],
        ),
      ),
    );
  }
}
