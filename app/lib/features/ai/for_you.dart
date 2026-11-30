import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/ai.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import '../customer/customer_providers.dart';
import '../customer/menu_widgets.dart';
import 'ai_widgets.dart';

final _forYouProvider = FutureProvider<List<(MenuItem, AiRanked)>>((ref) async {
  if (ref.watch(sessionProvider) == null) return const [];
  final offset = ref.watch(menuDayProvider);
  final day = todayLocal().add(Duration(days: offset));
  final menu = await ref.watch(menuProvider.future);
  final ranked = await ref.watch(aiRepositoryProvider).recommend(day);
  final byId = {for (final m in menu) m.dish.id: m};
  return [
    for (final r in ranked)
      if (byId[r.dishId] != null) (byId[r.dishId]!, r),
  ];
});

/// Horizontal "for you" strip on the home screen (signed-in users with a history).
class ForYouSection extends ConsumerWidget {
  const ForYouSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final items = ref.watch(_forYouProvider).value ?? const [];
    if (items.isEmpty) return const SizedBox.shrink();
    final offset = ref.watch(menuDayProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Row(
          children: [
            Text(
              l.forYou,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(width: 8),
            const AiBadge(),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 196,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final (m, r) = items[i];
              return SizedBox(
                width: 160,
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => context.push('/dish/${m.dish.id}?day=$offset'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DishImage(
                          path: m.dish.photoPath,
                          height: 84,
                          width: 160,
                          radius: 0,
                        ),
                        Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                m.dish.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                formatShekels(m.dish.priceAgorot),
                                style: const TextStyle(
                                  color: LokmaColors.terracotta,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                r.reasons.isEmpty
                                    ? ''
                                    : reasonText(r.reasons.first, l),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: LokmaColors.aiPurple,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
