import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/providers.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/menu/menu_providers.dart';

final kitchenRepositoryProvider = Provider<KitchenRepository>(
  (ref) => KitchenRepository(ref.watch(backendProvider)),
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
