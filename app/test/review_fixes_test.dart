import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/data/ai.dart';
import 'package:lokma/data/ai_repository.dart';
import 'package:lokma/data/catalog_repository.dart';
import 'package:lokma/data/order_repository.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/f1_ai_search/ai_search_screen.dart';
import 'package:lokma/features/f1_ai_search/widgets/ai_panel.dart';
import 'package:lokma/features/f5_kitchen_orders/widgets/kitchen_order_card.dart';
import 'package:lokma/features/kitchen/kitchen_providers.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:lokma/l10n/app_localizations_ar.dart';

class _Orders implements OrderRepository {
  final moves = <(String, OrderStatus)>[];
  @override
  Future<LokmaOrder> setStatus(String id, OrderStatus to) async {
    moves.add((id, to));
    return _order(to);
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Ai implements AiRepository {
  @override
  Future<AiSearchResult> search(String query, DateTime day) async =>
      throw AiException('LOKMA_INTERNAL');
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Catalog implements CatalogRepository {
  final menu = Completer<List<MenuItem>>();
  @override
  Future<List<MenuItem>> menuFor(DateTime day) => menu.future;
  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

LokmaOrder _order(OrderStatus s) => LokmaOrder(
  id: 'o1',
  number: 7,
  customerId: 'c',
  customerName: 'ليلى',
  kitchenId: 'k',
  kitchenName: 'مطبخ',
  forDay: DateTime(2026, 12, 14),
  fulfilment: Fulfilment.pickup,
  deliveryAddress: null,
  note: '',
  status: s,
  subtotalAgorot: 4500,
  deliveryFeeAgorot: 0,
  totalAgorot: 4500,
  createdAt: DateTime(2026, 12, 14, 10),
  items: const [],
);

final _l = AppLocalizationsAr();

Widget _app(Widget home) => MaterialApp(
  locale: const Locale('ar'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: home,
);

void main() {
  group('cancelling an accepted order (FR-504)', () {
    Future<_Orders> open(WidgetTester t, OrderStatus s) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final orders = _Orders();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            orderRepositoryProvider.overrideWithValue(orders),
            kitchenOrdersProvider.overrideWith((ref) async => const []),
            myDishesProvider.overrideWith((ref) async => const []),
          ],
          child: _app(Scaffold(body: KitchenOrderCard(order: _order(s)))),
        ),
      );
      await t.pumpAndSettle();
      return orders;
    }

    testWidgets('asks first, then cancels', (t) async {
      final orders = await open(t, OrderStatus.accepted);
      await t.tap(find.byKey(const Key('cancelAccepted')));
      await t.pumpAndSettle();
      expect(find.text(_l.cancelAcceptedConfirm), findsOneWidget);
      await t.tap(find.text(_l.no));
      await t.pumpAndSettle();
      expect(orders.moves, isEmpty);
      await t.tap(find.byKey(const Key('cancelAccepted')));
      await t.pumpAndSettle();
      await t.tap(find.text(_l.yes));
      await t.pumpAndSettle();
      expect(orders.moves, [('o1', OrderStatus.cancelled)]);
    });

    testWidgets('only accepted orders have this button', (t) async {
      await open(t, OrderStatus.sent);
      expect(find.byKey(const Key('cancelAccepted')), findsNothing);
    });
  });

  group('search screen', () {
    Future<_Catalog> open(WidgetTester t) async {
      final catalog = _Catalog();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            aiRepositoryProvider.overrideWithValue(_Ai()),
            catalogRepositoryProvider.overrideWithValue(catalog),
            myProfileProvider.overrideWith((ref) async => null),
          ],
          child: _app(const AiSearchScreen(initialQuery: 'كنافة')),
        ),
      );
      await t.pump();
      return catalog;
    }

    testWidgets('no internet says so', (t) async {
      final catalog = await open(t);
      catalog.menu.completeError(
        FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
      );
      await t.pumpAndSettle();
      expect(find.text(_l.errNetwork), findsOneWidget);
    });

    testWidgets('leaving before the answer is not an error', (t) async {
      for (final fails in [false, true]) {
        final catalog = await open(t);
        await t.pumpWidget(const SizedBox());
        fails
            ? catalog.menu.completeError(Exception('late'))
            : catalog.menu.complete(const []);
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
      }
    });
  });
}
