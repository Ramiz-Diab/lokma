import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/data/social.dart';
import 'package:lokma/features/orders/chat_screen.dart'
    show socialRepositoryProvider;
import 'package:lokma/features/menu/menu_providers.dart';

final dishProvider = FutureProvider.autoDispose.family<MenuItem?, String>(
  (ref, id) => ref.watch(catalogRepositoryProvider).dish(id),
);

final kitchenReviewsProvider = FutureProvider.autoDispose
    .family<List<Review>, String>(
      (ref, kitchenId) =>
          ref.watch(socialRepositoryProvider).kitchenReviews(kitchenId),
    );
