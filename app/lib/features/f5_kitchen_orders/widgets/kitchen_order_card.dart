import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/admin/report_sheet.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/widgets/order_status_label.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';

class KitchenOrderCard extends ConsumerStatefulWidget {
  final LokmaOrder order;
  const KitchenOrderCard({super.key, required this.order});

  @override
  ConsumerState<KitchenOrderCard> createState() => _KitchenOrderCardState();
}

class _KitchenOrderCardState extends ConsumerState<KitchenOrderCard> {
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
      OrderStatus.accepted => Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: const Key('cancelAccepted'),
              onPressed: _busy
                  ? null
                  : () => _move(
                      OrderStatus.cancelled,
                      confirm: l.cancelAcceptedConfirm,
                    ),
              child: Text(l.cancelOrder),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: FilledButton(
              onPressed: _busy ? null : () => _move(OrderStatus.ready),
              child: Text(l.markReady),
            ),
          ),
        ],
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
