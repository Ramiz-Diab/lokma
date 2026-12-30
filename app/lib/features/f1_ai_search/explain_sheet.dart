import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:lokma/core/providers.dart';
import 'package:lokma/core/theme.dart';
import 'package:lokma/core/widgets.dart';
import 'package:lokma/data/labels.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';

/// Template explanation from the dish's own data, used when the model is unavailable.
String fallbackExplanation(MenuItem m, AppLocalizations l) {
  final ing = m.dish.ingredients.trim().isEmpty
      ? ''
      : l.explainIngredients(m.dish.ingredients.trim());
  final tags = m.dish.tags.map((t) => t.label(l)).join('، ');
  final base = l.explainFallback(m.dish.name, m.kitchen.name, ing).trim();
  return tags.isEmpty ? base : '$base\n$tags';
}

final _explainProvider = FutureProvider.autoDispose
    .family<(String, bool), (MenuItem, String)>((ref, key) async {
      final (m, locale) = key;
      try {
        final text = await ref
            .watch(aiRepositoryProvider)
            .explain(m.dish.id, locale);
        if (text != null && text.trim().isNotEmpty) return (text.trim(), true);
      } catch (_) {
        // fall through to the template
      }
      return ('', false);
    });

class ExplainSheet extends ConsumerWidget {
  final MenuItem item;
  const ExplainSheet({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = ref.watch(localeProvider).languageCode;
    final async = ref.watch(_explainProvider((item, locale)));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const AiBadge(),
                const SizedBox(width: 8),
                Text(
                  l.explainTitle,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            async.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: CircularProgressIndicator(color: LokmaColors.aiPurple),
                ),
              ),
              error: (_, _) => Text(
                fallbackExplanation(item, l),
                style: const TextStyle(fontSize: 15, height: 1.7),
              ),
              data: (r) => Text(
                r.$2 ? r.$1 : fallbackExplanation(item, l),
                style: const TextStyle(fontSize: 15, height: 1.7),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              l.explainDisclaimer,
              style: const TextStyle(
                fontSize: 12,
                color: LokmaColors.muted,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
