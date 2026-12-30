import 'package:lokma/data/ai.dart';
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
List<AiRanked> keywordSearch(
  List<MenuItem> menu,
  String query, {
  int limit = 10,
}) {
  final words = normalizeText(query)
      .split(RegExp(r'[\s,،.!?؟]+'))
      .where((w) => w.length >= minSearchChars)
      .toSet();
  if (words.isEmpty) return const [];
  final scored = <(MenuItem, List<String>)>[];
  for (final m in menu) {
    final d = m.dish;
    final hay = normalizeText(
      '${d.name} ${d.description} ${d.ingredients} ${m.kitchen.name}',
    );
    final hits = words.where(hay.contains).toList();
    if (hits.isNotEmpty) scored.add((m, hits));
  }
  scored.sort((a, b) => b.$2.length.compareTo(a.$2.length));
  return [
    for (final (m, hits) in scored.take(limit))
      AiRanked(m.dish.id, [for (final w in hits) AiReason('keyword', w)]),
  ];
}
