import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lokma/core/errors.dart';
import 'package:lokma/core/geo.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/social.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/orders/chat_screen.dart'
    show socialRepositoryProvider;
import 'package:lokma/features/orders/review_card.dart' show StarsRow;
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/f2_cart_checkout/add_to_cart.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/menu_section.dart';
import 'package:lokma/features/menu/widgets/dish_image.dart';
import 'package:lokma/features/menu/widgets/rating_text.dart';
import 'package:lokma/features/menu/widgets/menu_dish_card.dart';

final _reviewsProvider = FutureProvider.autoDispose
    .family<List<Review>, String>(
      (ref, kitchenId) => ref
          .watch(socialRepositoryProvider)
          .kitchenReviews(kitchenId, limit: 20),
    );

/// Kitchen page (PRD FR-9, screen S-05): details, the day's menu and reviews.
class KitchenScreen extends ConsumerWidget {
  final String kitchenId;
  const KitchenScreen({super.key, required this.kitchenId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(kitchenProvider(kitchenId));
    return Scaffold(
      appBar: AppBar(),
      bottomNavigationBar: const SafeArea(child: CartBar()),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyError(e, l))),
        data: (k) => k == null
            ? Center(child: Text(l.kitchenUnavailable))
            : _body(context, ref, l, k),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l,
    Kitchen k,
  ) {
    final offset = ref.watch(menuDayProvider);
    final day = todayLocal().add(Duration(days: offset));
    final km = kitchenDistanceKm(k, ref.watch(browseTownProvider));
    final open = k.status == KitchenStatus.approved;
    final menu = ref.watch(menuProvider);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(kitchenProvider(kitchenId));
        ref.invalidate(menuProvider);
        ref.invalidate(_reviewsProvider(kitchenId));
        await ref.read(menuProvider.future);
      },
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DishImage(path: k.photoPath, height: 160, radius: 20),
          const SizedBox(height: 14),
          ScreenTitle(k.name, size: 26),
          const SizedBox(height: 4),
          Row(
            children: [
              RatingText(
                avg: k.ratingAvg,
                count: k.ratingCount,
                showCount: true,
              ),
              if (k.ratingCount > 0) const SizedBox(width: 8),
              Flexible(
                child: Text(
                  [if (km != null) l.kmAway(formatKm(km)), k.town].join(' · '),
                  style: const TextStyle(color: LokmaColors.muted),
                ),
              ),
            ],
          ),
          if (k.bio.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(k.bio, style: const TextStyle(height: 1.4)),
          ],
          if (!open) ...[
            const SizedBox(height: 12),
            AiNote(warn: true, text: l.kitchenNotTakingOrders),
          ],
          const SizedBox(height: 18),
          SectionTitle(l.menuTitle),
          const SizedBox(height: 8),
          const DayChips(),
          const SizedBox(height: 10),
          ...menu.when(
            loading: () => [
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [Text(friendlyError(e, l))],
            data: (all) {
              final mine = all.where((m) => m.kitchen.id == k.id).toList();
              if (mine.isEmpty) {
                return [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Text(
                      l.noDishesThisDay,
                      style: const TextStyle(color: LokmaColors.muted),
                    ),
                  ),
                ];
              }
              return [
                for (final m in mine)
                  MenuDishCard(
                    item: m,
                    day: day,
                    onTap: () => context.push('/dish/${m.dish.id}?day=$offset'),
                    onAdd: open ? () => quickAdd(context, ref, m, day) : null,
                  ),
              ];
            },
          ),
          const SizedBox(height: 10),
          _Reviews(kitchenId: k.id),
        ],
      ),
    );
  }
}

class _Reviews extends ConsumerWidget {
  final String kitchenId;
  const _Reviews({required this.kitchenId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final reviews = ref.watch(_reviewsProvider(kitchenId)).value;
    if (reviews == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.reviewsTitle),
        const SizedBox(height: 6),
        if (reviews.isEmpty)
          Text(l.noReviewsYet, style: const TextStyle(color: LokmaColors.muted))
        else
          for (final r in reviews)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StarsRow(stars: r.stars, size: 14),
                  const SizedBox(width: 8),
                  if (r.comment.isNotEmpty) Expanded(child: Text(r.comment)),
                ],
              ),
            ),
      ],
    );
  }
}
