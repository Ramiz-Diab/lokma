import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/models.dart';
import '../../data/orders.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(supabaseProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(supabaseProvider)),
);

/// Which day the customer is browsing (0 = today .. 6).
class MenuDayController extends Notifier<int> {
  @override
  int build() => 0;
  void set(int offset) => state = offset.clamp(0, 6);
}

final menuDayProvider = NotifierProvider<MenuDayController, int>(
  MenuDayController.new,
);

/// The category chip chosen on the home screen (null = all).
class HomeTagController extends Notifier<DishTag?> {
  @override
  DishTag? build() => null;
  void set(DishTag? tag) => state = tag;
}

final homeTagProvider = NotifierProvider<HomeTagController, DishTag?>(
  HomeTagController.new,
);

final menuProvider = FutureProvider<List<MenuItem>>((ref) {
  final offset = ref.watch(menuDayProvider);
  return ref
      .watch(catalogRepositoryProvider)
      .menuFor(todayLocal().add(Duration(days: offset)));
});

final myOrdersProvider = FutureProvider<List<LokmaOrder>>((ref) {
  if (ref.watch(sessionProvider) == null) return const [];
  return ref.watch(orderRepositoryProvider).mine();
});
