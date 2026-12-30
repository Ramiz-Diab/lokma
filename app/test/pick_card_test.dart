import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/f1_ai_search/ai_picks_section.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/l10n/app_localizations.dart';

const _kitchen = Kitchen(
  id: 'k1',
  ownerId: 'o1',
  name: 'حلويات ومعجنات سما',
  bio: '',
  town: 'الناصرة',
  delivers: false,
  deliveryFeeAgorot: 0,
  status: KitchenStatus.approved,
  ratingAvg: 0,
  ratingCount: 0,
);

final _items = [
  for (final id in ['a', 'b'])
    MenuItem(
      Dish(
        id: id,
        kitchenId: 'k1',
        name: 'مقلوبة دجاج مع باذنجان وقرنبيط',
        description: '',
        ingredients: '',
        priceAgorot: 12500,
        tags: const {},
        allergens: const {},
        allergensConfirmedAt: DateTime(2026, 12, 1),
        photoPath: null,
        isActive: true,
      ),
      _kitchen,
    ),
];

/// The dish cards must fit narrow screens and large system text.
/// A RenderFlex overflow fails the test by itself.
void main() {
  for (final (width, scale) in [
    (200.0, 1.0),
    (320.0, 1.0),
    (412.0, 1.0),
    (320.0, 1.6),
    (412.0, 2.0),
  ]) {
    testWidgets('pick cards fit ${width.toInt()}px at text x$scale', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = Size(width, 1600);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            sessionProvider.overrideWithValue(null),
            menuProvider.overrideWith((ref) async => _items),
            aiPicksProvider.overrideWithValue([
              for (final m in _items) (m, null),
            ]),
          ],
          child: MaterialApp(
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 1600),
                textScaler: TextScaler.linear(scale),
              ),
              child: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: AiPicksSection(),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.add), findsNWidgets(2));
      expect(t.takeException(), isNull);
    });
  }
}
