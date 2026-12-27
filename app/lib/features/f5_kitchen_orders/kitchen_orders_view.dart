import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/f5_kitchen_orders/widgets/kitchen_order_card.dart';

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
                ...g.fresh.map((o) => KitchenOrderCard(order: o)),
              ],
              if (g.active.isNotEmpty) ...[
                _Header('${l.inProgress} (${g.active.length})'),
                ...g.active.map((o) => KitchenOrderCard(order: o)),
              ],
              if (g.done.isNotEmpty) ...[
                _Header(l.doneOrders, color: LokmaColors.muted),
                ...g.done.take(20).map((o) => KitchenOrderCard(order: o)),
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
