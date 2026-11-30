import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../data/kitchen_repository.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../customer/customer_providers.dart';

final kitchenRepositoryProvider = Provider<KitchenRepository>(
  (ref) => KitchenRepository(ref.watch(supabaseProvider)),
);

/// The signed-in user's kitchen, or null if they haven't opened one.
final myKitchenProvider = FutureProvider<Kitchen?>((ref) async {
  if (ref.watch(sessionProvider) == null) return null;
  return ref.watch(kitchenRepositoryProvider).myKitchen();
});

final kitchenOrdersProvider = FutureProvider<List<LokmaOrder>>((ref) async {
  final kitchen = await ref.watch(myKitchenProvider.future);
  if (kitchen == null) return const [];
  return ref.watch(orderRepositoryProvider).forKitchen(kitchen.id);
});

final myDishesProvider = FutureProvider<List<Dish>>((ref) async {
  final kitchen = await ref.watch(myKitchenProvider.future);
  if (kitchen == null) return const [];
  return ref.watch(kitchenRepositoryProvider).myDishes(kitchen.id);
});
