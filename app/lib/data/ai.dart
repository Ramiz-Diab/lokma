import 'package:supabase_flutter/supabase_flutter.dart';

import 'models.dart';

/// Why a dish was suggested. Codes come from the server; the app translates them.
class AiReason {
  final String
  code; // price | tag | without | keyword | taste | kitchen_again | top_rated
  final Object? value;
  const AiReason(this.code, this.value);

  factory AiReason.fromJson(Map<String, dynamic> j) =>
      AiReason(j['code'] as String, j['value']);
}

class AiRanked {
  final String dishId;
  final List<AiReason> reasons;
  const AiRanked(this.dishId, this.reasons);

  factory AiRanked.fromJson(Map<String, dynamic> j) => AiRanked(
    j['dish_id'] as String,
    ((j['reasons'] as List?) ?? const [])
        .map((e) => AiReason.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class AiIntent {
  final int? maxPriceAgorot;
  final Set<DishTag> tags;
  final Set<Allergen> excludeAllergens;
  final List<String> keywords;
  const AiIntent({
    this.maxPriceAgorot,
    this.tags = const {},
    this.excludeAllergens = const {},
    this.keywords = const [],
  });

  bool get isEmpty =>
      maxPriceAgorot == null &&
      tags.isEmpty &&
      excludeAllergens.isEmpty &&
      keywords.isEmpty;

  factory AiIntent.fromJson(Map<String, dynamic> j) => AiIntent(
    maxPriceAgorot: (j['maxPriceAgorot'] as num?)?.toInt(),
    tags: ((j['tags'] as List?) ?? const [])
        .whereType<String>()
        .where(_isTag)
        .map(DishTag.fromDb)
        .toSet(),
    excludeAllergens: ((j['excludeAllergens'] as List?) ?? const [])
        .whereType<String>()
        .where(_isAllergen)
        .map(Allergen.fromDb)
        .toSet(),
    keywords: ((j['keywords'] as List?) ?? const [])
        .whereType<String>()
        .toList(),
  );
}

bool _isTag(String s) => DishTag.values.any((t) => t.name == s);
bool _isAllergen(String s) => Allergen.values.any((a) => a.db == s);

class AiSearchResult {
  final bool usedModel;
  final AiIntent intent;
  final List<AiRanked> results;
  const AiSearchResult(this.usedModel, this.intent, this.results);
}

class AiDraft {
  final bool usedModel;
  final String description;
  final Set<DishTag> tags;
  final Set<Allergen> allergens;
  final int priceLowAgorot;
  final int priceHighAgorot;
  final int? marketMedianAgorot;

  const AiDraft({
    required this.usedModel,
    required this.description,
    required this.tags,
    required this.allergens,
    required this.priceLowAgorot,
    required this.priceHighAgorot,
    this.marketMedianAgorot,
  });

  int get suggestedAgorot =>
      ((priceLowAgorot + priceHighAgorot) / 2 / 100).round() * 100;
}

class ForecastRow {
  final String dishId;
  final String dishName;
  final int suggested;
  final bool byWeekday;
  final double avgSold;
  final double avgLeftover;
  final String confidence;
  const ForecastRow({
    required this.dishId,
    required this.dishName,
    required this.suggested,
    required this.byWeekday,
    required this.avgSold,
    required this.avgLeftover,
    required this.confidence,
  });
}

class AiForecast {
  final DateTime day;
  final List<ForecastRow> rows;
  final String? tip;
  const AiForecast(this.day, this.rows, this.tip);
}

class AiException implements Exception {
  final String code;
  AiException(this.code);
  @override
  String toString() => code; // contains LOKMA_* so friendlyError() can translate it
}

/// Client for the `ai` Edge Function. The Gemini key lives only on the server.
class AiRepository {
  final SupabaseClient _db;
  AiRepository(this._db);

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final res = await _db.functions.invoke('ai', body: body);
      final data = res.data;
      if (data is Map<String, dynamic>) {
        if (data['error'] != null) throw AiException(data['error'] as String);
        return data;
      }
      throw AiException('LOKMA_INTERNAL');
    } on FunctionException catch (e) {
      final d = e.details;
      throw AiException(
        d is Map && d['error'] is String
            ? d['error'] as String
            : 'LOKMA_INTERNAL',
      );
    }
  }

  Future<AiSearchResult> search(String query, DateTime day) async {
    final j = await _call({
      'action': 'search',
      'query': query,
      'day': dbDate(day),
    });
    return AiSearchResult(
      j['ai'] == true,
      AiIntent.fromJson(j['intent'] as Map<String, dynamic>),
      (j['results'] as List)
          .map((e) => AiRanked.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<List<AiRanked>> recommend(DateTime day) async {
    final j = await _call({'action': 'recommend', 'day': dbDate(day)});
    return (j['results'] as List)
        .map((e) => AiRanked.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<AiDraft> draft(String name, String notes, String locale) async {
    final j = await _call({
      'action': 'draft',
      'name': name,
      'notes': notes,
      'locale': locale,
    });
    return AiDraft(
      usedModel: j['ai'] == true,
      description: j['description'] as String,
      tags: (j['tags'] as List)
          .whereType<String>()
          .where(_isTag)
          .map(DishTag.fromDb)
          .toSet(),
      allergens: (j['allergens'] as List)
          .whereType<String>()
          .where(_isAllergen)
          .map(Allergen.fromDb)
          .toSet(),
      priceLowAgorot: (j['priceLowAgorot'] as num).toInt(),
      priceHighAgorot: (j['priceHighAgorot'] as num).toInt(),
      marketMedianAgorot: (j['marketMedianAgorot'] as num?)?.toInt(),
    );
  }

  /// Returns the model's explanation, or null when the model is unavailable.
  Future<String?> explain(String dishId, String locale) async {
    final j = await _call({
      'action': 'explain',
      'dish_id': dishId,
      'locale': locale,
    });
    return j['text'] as String?;
  }

  Future<AiForecast> forecast(String locale, {int daysAhead = 1}) async {
    final j = await _call({
      'action': 'forecast',
      'locale': locale,
      'days_ahead': daysAhead,
    });
    return AiForecast(
      DateTime.parse(j['day'] as String),
      (j['rows'] as List)
          .map(
            (e) => ForecastRow(
              dishId: e['dish_id'] as String,
              dishName: e['dish_name'] as String,
              suggested: (e['suggested'] as num).toInt(),
              byWeekday: e['basis'] == 'weekday',
              avgSold: (e['avg_sold'] as num).toDouble(),
              avgLeftover: (e['avg_leftover'] as num).toDouble(),
              confidence: e['confidence'] as String,
            ),
          )
          .toList(),
      j['tip'] as String?,
    );
  }
}
