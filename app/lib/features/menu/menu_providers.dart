import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/geo.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/data/catalog_repository.dart';
import 'package:lokma/data/order_repository.dart';

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(backendProvider)),
);

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(ref.watch(backendProvider)),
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

/// The "up to ₪40" chip on the home screen (wireframe S-03).
const cheapLimitAgorot = 4000;

class HomeCheapController extends Notifier<bool> {
  @override
  bool build() => false;
  void toggle() => state = !state;
}

final homeCheapProvider = NotifierProvider<HomeCheapController, bool>(
  HomeCheapController.new,
);

/// The home filters (category chip and price chip) as one test.
bool passesHomeFilters(MenuItem m, {DishTag? tag, bool cheap = false}) =>
    (tag == null || m.dish.tags.contains(tag)) &&
    (!cheap || m.dish.priceAgorot <= cheapLimitAgorot);

/// The town distances are measured from: the one picked on the home screen,
/// else the profile's town. Null for guests who haven't picked one yet.
class BrowseTownController extends Notifier<String?> {
  @override
  String? build() {
    final t = ref.watch(myProfileProvider).value?.town;
    return t != null && townCentres.containsKey(t) ? t : null;
  }

  void set(String town) => state = town;
}

final browseTownProvider = NotifierProvider<BrowseTownController, String?>(
  BrowseTownController.new,
);

/// Kitchen radius in km: 10 by default, 25 after "widen" (FR-7).
class RadiusController extends Notifier<double> {
  @override
  double build() => defaultRadiusKm;
  void widen() => state = widerRadiusKm;
}

final radiusProvider = NotifierProvider<RadiusController, double>(
  RadiusController.new,
);

final kitchenProvider = FutureProvider.autoDispose.family<Kitchen?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).kitchen(id),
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
