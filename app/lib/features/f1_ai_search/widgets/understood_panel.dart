import 'package:flutter/material.dart';

import 'package:lokma/core/format.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/labels.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';

/// "What I understood": the price, kinds of dish and "without X" the AI read
/// from the request, as small chips.
class UnderstoodPanel extends StatelessWidget {
  final AiSearchResult result;
  const UnderstoodPanel({super.key, required this.result});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final res = result;
    final it = res.intent;
    final chips = <String>[
      if (it.maxPriceAgorot != null)
        l.maxPrice(formatShekels(it.maxPriceAgorot!)),
      ...it.tags.map((t) => t.label(l)),
      ...it.excludeAllergens
          .where(
            (a) =>
                a != Allergen.peanuts ||
                !it.excludeAllergens.contains(Allergen.treeNuts),
          )
          .map((a) => l.rWithout(a.label(l))),
      // Fish is also an allergen: don't show "without fish" twice.
      ...it.excludeTags
          .where(
            (t) =>
                t != DishTag.fish ||
                !it.excludeAllergens.contains(Allergen.fish),
          )
          .map((t) => l.rWithout(t.label(l))),
      ...it.keywords,
    ];
    return AiPanel(
      title: l.understoodTitle,
      usedModel: res.usedModel,
      child: chips.isEmpty
          ? Text(l.understoodNothing)
          : Wrap(
              spacing: 6,
              runSpacing: 6,
              children: chips
                  .map(
                    (c) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        c,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
    );
  }
}
