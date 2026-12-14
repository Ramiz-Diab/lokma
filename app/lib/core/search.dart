import '../data/ai.dart';
import '../data/orders.dart';

/// Shortest query the smart search accepts (US-2: shorter never sends).
const minSearchChars = 2;

/// Plain keyword search over the menu, used when the AI service fails
/// (PRD US-2: "smart search isn't available, showing regular results").
/// Dishes matching more words come first; at most [limit] (FR-8: up to 10).
List<AiRanked> keywordSearch(
  List<MenuItem> menu,
  String query, {
  int limit = 10,
}) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'[\s,،.!?؟]+'))
      .where((w) => w.length >= minSearchChars)
      .toSet();
  if (words.isEmpty) return const [];
  final scored = <(MenuItem, List<String>)>[];
  for (final m in menu) {
    final d = m.dish;
    final hay = '${d.name} ${d.description} ${d.ingredients} ${m.kitchen.name}'
        .toLowerCase();
    final hits = words.where(hay.contains).toList();
    if (hits.isNotEmpty) scored.add((m, hits));
  }
  scored.sort((a, b) => b.$2.length.compareTo(a.$2.length));
  return [
    for (final (m, hits) in scored.take(limit))
      AiRanked(m.dish.id, [for (final w in hits) AiReason('keyword', w)]),
  ];
}
