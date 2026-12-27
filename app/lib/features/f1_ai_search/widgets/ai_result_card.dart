import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/features/menu/widgets/menu_dish_card.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';

/// A dish the AI found, with the reasons it picked it ("light · under 40 ₪").
class AiResultCard extends ConsumerWidget {
  final MenuItem item;
  final AiRanked ranked;
  final DateTime day;
  const AiResultCard({
    super.key,
    required this.item,
    required this.ranked,
    required this.day,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MenuDishCard(
          item: item,
          day: day,
          onTap: () => context.push(
            '/dish/${item.dish.id}?day=${ref.read(menuDayProvider)}',
          ),
        ),
        if (ranked.reasons.isNotEmpty)
          Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 10),
            child: Row(
              children: [
                const Icon(aiIcon, size: 14, color: LokmaColors.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    ranked.reasons
                        .map((r) => reasonText(r, l))
                        .where((s) => s.isNotEmpty)
                        .join(' · '),
                    style: const TextStyle(
                      fontSize: 12,
                      color: LokmaColors.accentDeep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
