// Cart checkout against the LOCAL Supabase stack: several dishes, one order.
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/cart.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:uuid/uuid.dart';

import 'helpers.dart';

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'a cart with two dishes becomes one order and takes portions from both',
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
      try {
        await adminDb.rpc(
          'admin_set_kitchen_status',
          params: {'p_kitchen_id': kitchen.id, 'p_status': 'approved'},
        );
      } catch (_) {}

      Future<Dish> dish(String name, int price) async {
        final d = await kitchens.createDish(
          kitchen!.id,
          DishInput(
            name: '$name ${DateTime.now().millisecondsSinceEpoch}',
            description: '',
            ingredients: '',
            priceAgorot: price,
            tags: const {},
            allergens: const {},
            allergensConfirmed: true,
          ),
        );
        await kitchens.setPortions(d.id, todayLocal(), 4);
        return d;
      }

      final maqluba = await dish('مقلوبة', 4500);
      final soup = await dish('شوربة', 2000);
      final cart = Cart.empty
          .add(kitchen, todayLocal(), maqluba, 2, maxQty: 4)
          .add(kitchen, todayLocal(), soup, 1, maxQty: 4);

      final order = await OrderRepository(custDb).place(
        kitchenId: cart.kitchen!.id,
        day: cart.day!,
        fulfilment: Fulfilment.pickup,
        items: cart.items,
        idempotencyKey: const Uuid().v4(),
      );
      expect(order.items, hasLength(2));
      expect(order.subtotalAgorot, cart.subtotalAgorot);
      expect(order.totalAgorot, 2 * 4500 + 2000);

      final menu = await CatalogRepository(custDb).menuFor(todayLocal());
      int left(Dish d) => menu
          .firstWhere((m) => m.dish.id == d.id)
          .dish
          .dayOf(todayLocal())!
          .portionsLeft;
      expect(left(maqluba), 2);
      expect(left(soup), 3);

      // Clean up: the cook declines, which gives the portions back.
      await OrderRepository(cookDb).setStatus(order.id, OrderStatus.rejected);
    },
    skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase',
  );
}
