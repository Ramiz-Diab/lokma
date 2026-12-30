import 'package:lokma/core/refusals.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

/// Shortest query the smart search accepts (US-2: shorter never sends).
const minSearchChars = 2;

/// One spelling for Arabic variants, so "مجدرة" finds "مجدّرة" (the same rules
/// as normalize() in firebase/functions/src/rules.ts).
String normalizeText(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[\u0640\u064B-\u0652]'), '')
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll(RegExp('[ىئ]'), 'ي')
    .replaceAll('ؤ', 'و')
    .replaceAll('ة', 'ه');

/// Plain keyword search over the menu, used when the AI service fails
/// (PRD US-2: "smart search isn't available, showing regular results").
/// Dishes matching more words come first; at most [limit] (FR-8: up to 10).
/// Dishes with something the request refuses are never returned (FR-103).
AiSearchResult fallbackSearch(
  List<MenuItem> menu,
  String query, {
  int limit = 10,
}) {
  final text = normalizeText(query);
  final no = Refusals.parse(text);
  final words = no.isEmpty
      ? text
            .split(RegExp(r'[\s,،.!?؟]+'))
            .where((w) => w.length >= minSearchChars)
            .toSet()
      : no.wanted;
  final intent = AiIntent(excludeAllergens: no.allergens, excludeTags: no.tags);
  final without = [
    for (final a in no.allergens)
      if (a != Allergen.peanuts || !no.allergens.contains(Allergen.treeNuts))
        AiReason('without', a.db),
  ];
  final scored = <(MenuItem, List<String>)>[];
  for (final m in menu) {
    final d = m.dish;
    final dishText = normalizeText(
      '${d.name} ${d.description} ${d.ingredients}',
    );
    if (no.hits(d, dishText)) continue;
    final hay = '$dishText ${normalizeText(m.kitchen.name)}';
    scored.add((m, words.where(hay.contains).toList()));
  }
  // "Without nuts" alone, or with words no dish has: every dish left fits.
  final anyHit = scored.any((e) => e.$2.isNotEmpty);
  if (anyHit || no.isEmpty) scored.removeWhere((e) => e.$2.isEmpty);
  scored.sort((a, b) => b.$2.length.compareTo(a.$2.length));
  return AiSearchResult(false, intent, [
    for (final (m, hits) in scored.take(limit))
      AiRanked(m.dish.id, [
        for (final w in hits) AiReason('keyword', w),
        ...without,
      ]),
  ]);
}
