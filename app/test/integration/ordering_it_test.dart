// Customer ordering flow against the LOCAL Supabase stack.
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';

import 'helpers.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';


void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'menu → order → live status → address after acceptance',
    () async {
      final cookDb = await loginTestUser('+972500000001', '111111');
      final custDb = await loginTestUser('+972500000002', '222222');
      final adminDb = await loginTestUser('+972500000009', '999999');
      final kitchens = KitchenRepository(cookDb);

      var kitchen = await kitchens.myKitchen();
      kitchen ??= await kitchens.createKitchen(
        const KitchenInput(
          name: 'مطبخ الفحص',
          bio: '',
          town: 'الناصرة',
          delivers: true,
          deliveryFeeAgorot: 1000,
          address: 'عنوان الفحص 1',
          pickupNotes: '',
        ),
      );
      // Approve (the admin flag is set by scripts/smoke.mjs; if not admin this is a no-op error).
      try {
        await adminDb.rpc(
          'admin_set_kitchen_status',
          params: {'p_kitchen_id': kitchen.id, 'p_status': 'approved'},
        );
      } catch (_) {}

      final dish = await kitchens.createDish(
        kitchen.id,
        DishInput(
          name: 'محشي ${DateTime.now().millisecondsSinceEpoch}',
          description: '',
          ingredients: 'رز، كوسا',
          priceAgorot: 5000,
          tags: const {DishTag.hearty},
          allergens: const {},
          allergensConfirmed: true,
        ),
      );
      await kitchens.setPortions(dish.id, todayLocal(), 3);

      // Guest browsing works too.
      final guest = CatalogRepository(
        SupabaseClient(Env.supabaseUrl, Env.supabaseAnonKey),
      );
      final menu = await guest.menuFor(todayLocal());
      final onMenu = menu.where((m) => m.dish.id == dish.id).toList();
      expect(
        onMenu,
        hasLength(1),
        reason: 'approved kitchen + confirmed dish is on the public menu',
      );
      expect(onMenu.first.dish.dayOf(todayLocal())!.portionsLeft, 3);

      final orders = OrderRepository(custDb);
      final key = const Uuid().v4();
      final order = await orders.place(
        kitchenId: kitchen.id,
        day: todayLocal(),
        fulfilment: Fulfilment.delivery,
        items: {dish.id: 2},
        idempotencyKey: key,
        deliveryAddress: 'حي الفاخورة',
      );
      expect(order.totalAgorot, 2 * 5000 + 1000);
      expect(order.items.single.qty, 2);
      expect(order.kitchenName, kitchen.name);

      final again = await orders.place(
        kitchenId: kitchen.id,
        day: todayLocal(),
        fulfilment: Fulfilment.delivery,
        items: {dish.id: 2},
        idempotencyKey: key,
        deliveryAddress: 'حي الفاخورة',
      );
      expect(again.id, order.id, reason: 'same idempotency key → same order');

      await expectLater(
        orders.place(
          kitchenId: kitchen.id,
          day: todayLocal(),
          fulfilment: Fulfilment.pickup,
          items: {dish.id: 2},
          idempotencyKey: const Uuid().v4(),
        ),
        throwsA(
          isA<PostgrestException>().having(
            (e) => e.message,
            'message',
            contains('LOKMA_SOLD_OUT'),
          ),
        ),
      );

      expect((await orders.mine()).any((o) => o.id == order.id), isTrue);

      // Live status via Realtime.
      final statuses = <OrderStatus>[];
      final sub = orders.statusStream(order.id).listen(statuses.add);
      await Future<void>.delayed(const Duration(seconds: 2));
      await OrderRepository(cookDb).setStatus(order.id, OrderStatus.accepted);
      for (var i = 0; i < 20 && !statuses.contains(OrderStatus.accepted); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      await sub.cancel();
      expect(
        statuses,
        contains(OrderStatus.accepted),
        reason: 'realtime pushed the acceptance',
      );

      expect(await orders.pickupAddress(order.id), isNotNull);
    },
    skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase',
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
