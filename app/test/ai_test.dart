import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/features/ai/ai_widgets.dart';
import 'package:lokma/l10n/app_localizations.dart';

void main() {
  test('AiIntent ignores unknown values from the server', () {
    final i = AiIntent.fromJson({
      'maxPriceAgorot': 4000,
      'tags': ['light', 'pizza'],
      'excludeAllergens': ['tree_nuts', 'plutonium'],
      'keywords': ['مقلوبة', 3],
    });
    expect(i.maxPriceAgorot, 4000);
    expect(i.tags, {DishTag.light});
    expect(i.excludeAllergens, {Allergen.treeNuts});
    expect(i.keywords, ['مقلوبة']);
  });

  test('reason codes are translated in all three languages', () async {
    for (final code in ['ar', 'he', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      expect(reasonText(const AiReason('price', 3400), l), contains('34'));
      expect(
        reasonText(const AiReason('without', 'tree_nuts'), l),
        isNotEmpty,
      );
      expect(reasonText(const AiReason('tag', 'light'), l), isNotEmpty);
      expect(reasonText(const AiReason('kitchen_again', null), l), isNotEmpty);
      expect(reasonText(const AiReason('unknown', null), l), isEmpty);
    }
    final ar = await AppLocalizations.delegate.load(const Locale('ar'));
    expect(
      reasonText(const AiReason('without', 'tree_nuts'), ar),
      contains('مكسرات'),
    );
  });

  test('draft suggested price rounds to whole shekels', () {
    const d = AiDraft(
      usedModel: false,
      description: 'x',
      tags: {},
      allergens: {},
      priceLowAgorot: 4300,
      priceHighAgorot: 5800,
    );
    expect(d.suggestedAgorot, 5100);
  });
}
