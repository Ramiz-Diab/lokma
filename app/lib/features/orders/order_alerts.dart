import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/providers.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/widgets/order_status_label.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';

final _customerStatusesProvider = StreamProvider<Map<String, OrderStatus>>((
  ref,
) {
  final uid = ref.watch(sessionProvider)?.user.id;
  if (uid == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).customerStatuses(uid);
});

final _kitchenStatusesProvider = StreamProvider<Map<String, OrderStatus>>((
  ref,
) {
  final kitchen = ref.watch(myKitchenProvider).value;
  if (kitchen == null) return const Stream.empty();
  return ref.watch(orderRepositoryProvider).kitchenStatuses(kitchen.id);
});

/// Pure diff used by the alerts: which orders are new, and which changed status.
({List<String> added, Map<String, OrderStatus> changed}) diffStatuses(
  Map<String, OrderStatus>? before,
  Map<String, OrderStatus> after,
) {
  if (before == null) return (added: const [], changed: const {});
  final added = <String>[];
  final changed = <String, OrderStatus>{};
  after.forEach((id, s) {
    final old = before[id];
    if (old == null) {
      added.add(id);
    } else if (old != s) {
      changed[id] = s;
    }
  });
  return (added: added, changed: changed);
}

/// In-app alerts (push notifications come in M8): wraps the shell and listens to
/// Realtime for the customer's and the kitchen's orders while the app is open.
class OrderAlerts extends ConsumerWidget {
  final Widget child;
  const OrderAlerts({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);

    ref.listen(_kitchenStatusesProvider, (prev, next) {
      final after = next.value;
      if (after == null) return;
      final d = diffStatuses(prev?.value, after);
      if (d.added.any((id) => after[id] == OrderStatus.sent)) {
        showSnack(context, l.newOrderArrived);
      }
      if (d.added.isNotEmpty || d.changed.isNotEmpty) {
        ref.invalidate(kitchenOrdersProvider);
      }
    });

    ref.listen(_customerStatusesProvider, (prev, next) {
      final after = next.value;
      if (after == null) return;
      final d = diffStatuses(prev?.value, after);
      if (d.changed.isNotEmpty) {
        showSnack(
          context,
          l.orderStatusChanged(d.changed.values.last.label(l)),
        );
        ref.invalidate(myOrdersProvider);
      }
    });

    return child;
  }
}
