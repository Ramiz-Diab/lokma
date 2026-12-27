import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/orders/review_card.dart' show StarsRow;
import 'package:lokma/features/menu/dish_providers.dart';

class RecentReviews extends ConsumerWidget {
  final String kitchenId;
  const RecentReviews({super.key, required this.kitchenId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final reviews =
        ref.watch(kitchenReviewsProvider(kitchenId)).value ?? const [];
    final withText = reviews
        .where((r) => r.comment.isNotEmpty)
        .take(3)
        .toList();
    if (withText.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.recentReviews,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          ...withText.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StarsRow(stars: r.stars, size: 14),
                  const SizedBox(width: 8),
                  Expanded(child: Text(r.comment)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
