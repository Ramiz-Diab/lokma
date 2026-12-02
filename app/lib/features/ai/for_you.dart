import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/avoid.dart';
import '../../core/providers.dart';
import '../../core/widgets.dart';
import '../../data/ai.dart';
import '../../data/models.dart';
import '../../data/orders.dart';
import '../../l10n/app_localizations.dart';
import '../customer/cart_screen.dart';
import '../customer/customer_providers.dart';
import '../customer/menu_widgets.dart';
import 'ai_widgets.dart';

/// AI-ranked dishes for the signed-in user (empty for guests or on failure).
final _rankedProvider = FutureProvider<List<AiRanked>>((ref) async {
  if (ref.watch(sessionProvider) == null) return const [];
  final offset = ref.watch(menuDayProvider);
  final day = todayLocal().add(Duration(days: offset));
  try {
    return await ref.watch(aiRepositoryProvider).recommend(day);
  } catch (_) {
    return const []; // The picks fall back to the best-rated safe dishes.
  }
});

/// Up to 4 picks: AI-ranked first, then the best-rated dishes, never one the
/// customer avoids, never sold out, and only in the chosen category.
final aiPicksProvider = Provider<List<(MenuItem, AiRanked?)>>((ref) {
  final offset = ref.watch(menuDayProvider);
  final day = todayLocal().add(Duration(days: offset));
  final menu = ref.watch(menuProvider).value ?? const <MenuItem>[];
  final ranked = ref.watch(_rankedProvider).value ?? const <AiRanked>[];
  final avoid = ref.watch(avoidProvider);
  final tag = ref.watch(homeTagProvider);
  bool ok(MenuItem m) =>
      isSafeFor(m.dish, avoid) &&
      (m.dish.dayOf(day)?.portionsLeft ?? 0) > 0 &&
      (tag == null || m.dish.tags.contains(tag));
  final byId = {for (final m in menu) m.dish.id: m};
  final out = <(MenuItem, AiRanked?)>[];
  final seen = <String>{};
  for (final r in ranked) {
    final m = byId[r.dishId];
    if (m != null && ok(m) && seen.add(m.dish.id)) out.add((m, r));
  }
  for (final m in menu) {
    if (out.length >= 4) break;
    if (ok(m) && seen.add(m.dish.id)) out.add((m, null));
  }
  return out.take(4).toList();
});

/// "AI picked these for you": a two-column grid on the home screen.
class AiPicksSection extends ConsumerWidget {
  const AiPicksSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final picks = ref.watch(aiPicksProvider);
    final avoid = ref.watch(avoidProvider);
    final offset = ref.watch(menuDayProvider);
    final day = todayLocal().add(Duration(days: offset));
    if (ref.watch(menuProvider).value?.isEmpty ?? true) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.aiPicks, ai: true),
        const SizedBox(height: 2),
        Text(
          avoid.isEmpty
              ? l.aiPicksSubNone
              : l.aiPicksSub(joinAllergens(avoid, l)),
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFFC2410C),
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 12),
        if (picks.isEmpty)
          EmptyPanel(text: l.noResults)
        else
          GridView(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: 244,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (m, r) in picks)
                PickCard(
                  item: m,
                  flag: avoidFlag(m.dish, avoid, l),
                  reason: r == null || r.reasons.isEmpty
                      ? null
                      : reasonText(r.reasons.first, l),
                  onTap: () => context.push('/dish/${m.dish.id}?day=$offset'),
                  onAdd: () => quickAdd(context, ref, m, day),
                ),
            ],
          ),
      ],
    );
  }
}
