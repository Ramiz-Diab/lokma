import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/menu/menu_providers.dart';

final orderProvider = FutureProvider.autoDispose.family<LokmaOrder, String>(
  (ref, id) => ref.watch(orderRepositoryProvider).get(id),
);

/// Live status from Realtime; falls back to the fetched order's status.
final liveStatusProvider = StreamProvider.autoDispose
    .family<OrderStatus, String>(
      (ref, id) => ref.watch(orderRepositoryProvider).statusStream(id),
    );

final pickupAddressProvider = FutureProvider.autoDispose
    .family<String?, (String, OrderStatus)>(
      (ref, key) => ref.watch(orderRepositoryProvider).pickupAddress(key.$1),
    );
