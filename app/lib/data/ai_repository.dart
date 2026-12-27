import 'package:cloud_functions/cloud_functions.dart';
import 'package:lokma/core/backend.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/ai.dart';

/// Client for the `ai` Cloud Function. The Gemini key lives only on the server.
class AiRepository {
  final Backend _b;
  AiRepository(this._b);

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    try {
      final data = await _b.call('ai', body);
      if (data is Map<String, dynamic>) return data;
      throw AiException('LOKMA_INTERNAL');
    } on FirebaseFunctionsException catch (e) {
      final m = e.message ?? '';
      throw AiException(m.startsWith('LOKMA_') ? m : 'LOKMA_INTERNAL');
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
          .where(isTag)
          .map(DishTag.fromDb)
          .toSet(),
      allergens: (j['allergens'] as List)
          .whereType<String>()
          .where(isAllergen)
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
