import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokma/core/providers.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/order_repository.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/f2_cart_checkout/cart_provider.dart';
import 'package:lokma/features/f2_cart_checkout/cart_screen.dart';
import 'package:lokma/features/menu/menu_providers.dart';
import 'package:lokma/l10n/app_localizations.dart';

const _kitchen = Kitchen(
  id: 'k1',
  ownerId: 'o1',
  name: 'مطبخ',
  bio: '',
  town: 'الناصرة',
  delivers: false,
  deliveryFeeAgorot: 0,
  status: KitchenStatus.approved,
  ratingAvg: 0,
  ratingCount: 0,
);

Dish _dish(String id) => Dish(
  id: id,
  kitchenId: 'k1',
  name: id,
  description: '',
  ingredients: '',
  priceAgorot: 3500,
  tags: const {},
  allergens: const {},
  allergensConfirmedAt: DateTime(2026, 12, 1),
  photoPath: null,
  isActive: true,
);

/// Orders stay "sending" until the test completes [reply].
class _SlowOrders implements OrderRepository {
  final reply = Completer<LokmaOrder>();
  final keys = <String>[];

  @override
  Future<LokmaOrder> place({
    required String kitchenId,
    required DateTime day,
    required Fulfilment fulfilment,
    required Map<String, int> items,
    required String idempotencyKey,
    String note = '',
    String? deliveryAddress,
  }) {
    keys.add(idempotencyKey);
    return reply.future;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _order = LokmaOrder.fromJson({
  'id': 'o1',
  'number': 1,
  'customer_id': 'c1',
  'customer_name': 'سامي',
  'kitchen_id': 'k1',
  'kitchen_name': 'مطبخ',
  'for_day': '2026-12-14',
  'fulfilment': 'pickup',
  'delivery_address': null,
  'note': '',
  'status': 'sent',
  'subtotal_agorot': 3500,
  'delivery_fee_agorot': 0,
  'total_agorot': 3500,
  'created_at': '2026-12-14T08:00:00.000Z',
  'items': [
    {
      'dish_id': 'knafeh',
      'dish_name': 'كنافة',
      'qty': 1,
      'unit_price_agorot': 3500,
    },
  ],
});

void main() {
  final day = DateTime(2026, 12, 14);

  Future<(ProviderContainer, GoRouter, _SlowOrders)> openCart(
    WidgetTester t,
  ) async {
    final orders = _SlowOrders();
    final container = ProviderContainer(
      overrides: [
        sessionProvider.overrideWithValue(
          const Session(SessionUser('c1', 'c1@lokma.test')),
        ),
        myProfileProvider.overrideWith((ref) async => null),
        orderRepositoryProvider.overrideWithValue(orders),
        menuProvider.overrideWith((ref) async => const []),
        myOrdersProvider.overrideWith((ref) async => const []),
      ],
    );
    addTearDown(container.dispose);
    container
        .read(cartProvider.notifier)
        .add(_kitchen, day, _dish('knafeh'), 1, maxQty: 4);
    final router = GoRouter(
      initialLocation: '/cart',
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold()),
        GoRoute(path: '/cart', builder: (_, _) => const CartScreen()),
        GoRoute(path: '/order/:id', builder: (_, _) => const Scaffold()),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await t.pumpAndSettle();
    return (container, router, orders);
  }

  Future<void> tapOrder(WidgetTester t) async {
    await t.tap(find.byKey(const Key('placeOrder')));
    await t.pump();
  }

  testWidgets('the cart empties even if the customer leaves while sending', (
    t,
  ) async {
    final (container, router, orders) = await openCart(t);
    await tapOrder(t);
    router.go('/');
    await t.pumpAndSettle();
    orders.reply.complete(_order);
    await t.pumpAndSettle();
    expect(orders.keys, hasLength(1));
    expect(container.read(cartProvider).isEmpty, isTrue);
  });

  testWidgets('coming back and ordering again reuses the same key', (t) async {
    final (container, router, orders) = await openCart(t);
    await tapOrder(t);
    router.go('/');
    await t.pumpAndSettle();
    router.go('/cart');
    await t.pumpAndSettle();
    await tapOrder(t);
    expect(orders.keys, hasLength(2));
    expect(orders.keys.toSet(), hasLength(1), reason: 'one order, not two');
    orders.reply.complete(_order);
    await t.pumpAndSettle();
    expect(container.read(cartProvider).isEmpty, isTrue);
  });

  testWidgets('a dish added while sending stays in the cart', (t) async {
    final (container, router, orders) = await openCart(t);
    await tapOrder(t);
    router.go('/');
    await t.pumpAndSettle();
    container
        .read(cartProvider.notifier)
        .add(_kitchen, day, _dish('fatayer'), 2, maxQty: 4);
    orders.reply.complete(_order);
    await t.pumpAndSettle();
    expect(container.read(cartProvider).items, {'fatayer': 2});
  });
}
