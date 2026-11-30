// AI repository against the LOCAL stack (needs `npx supabase functions serve`).
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers.dart';

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'search, draft, explain, forecast and recommend through the Edge Function',
    () async {
      final cook = AiRepository(await loginTestUser('+972500000001', '111111'));
      final guest = AiRepository(
        SupabaseClient(Env.supabaseUrl, Env.supabaseAnonKey),
      );

      final s = await guest.search(
        'بدي إشي خفيف بأقل من 40 شيكل',
        todayLocal(),
      );
      expect(s.intent.maxPriceAgorot, 4000);
      expect(s.intent.tags, contains(DishTag.light));

      final d = await cook.draft('كبة مقلية', 'برغل ولحمة وصنوبر', 'ar');
      expect(d.allergens, containsAll([Allergen.gluten, Allergen.treeNuts]));
      expect(d.priceLowAgorot, lessThanOrEqualTo(d.priceHighAgorot));
      expect(d.description, isNotEmpty);

      await expectLater(
        guest.draft('كبة', '', 'ar'),
        throwsA(
          isA<AiException>().having((e) => e.code, 'code', contains('AUTH')),
        ),
      );

      final f = await cook.forecast('ar');
      expect(f.rows, isA<List<ForecastRow>>());

      final r = await cook.recommend(todayLocal());
      expect(r, isA<List<AiRanked>>());
    },
    skip: enabled
        ? false
        : 'set LOKMA_IT=1 and run local Supabase + functions serve',
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
