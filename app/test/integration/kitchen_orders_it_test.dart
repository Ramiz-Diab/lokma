// Cook-side order handling against the LOCAL Supabase stack.
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:uuid/uuid.dart';

import 'helpers.dart';

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'cook sees a new order live, then accept → ready → picked up; decline restores portions',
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
          delivers: false,
          deliveryFeeAgorot: 0,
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
      final dish = await kitchens.createDish(
        kitchen.id,
        DishInput(
          name: 'كبة ${DateTime.now().millisecondsSinceEpoch}',
          description: '',
          ingredients: 'برغل',
          priceAgorot: 4000,
          tags: const {},
          allergens: const {Allergen.gluten},
          allergensConfirmed: true,
        ),
      );
      await kitchens.setPortions(dish.id, todayLocal(), 4);

      final cookOrders = OrderRepository(cookDb);
      final custOrders = OrderRepository(custDb);

      // Cook listens live.
      final seen = <Map<String, OrderStatus>>[];
      final sub = cookOrders.kitchenStatuses(kitchen.id).listen(seen.add);
      await Future<void>.delayed(const Duration(seconds: 2));

      Future<LokmaOrder> place(int qty) => custOrders.place(
        kitchenId: kitchen!.id,
        day: todayLocal(),
        fulfilment: Fulfilment.pickup,
        items: {dish.id: qty},
        idempotencyKey: const Uuid().v4(),
        note: 'بدون بصل',
      );

      final a = await place(1);
      for (
        var i = 0;
        i < 40 && !seen.any((m) => m[a.id] == OrderStatus.sent);
        i++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      expect(
        seen.any((m) => m[a.id] == OrderStatus.sent),
        isTrue,
        reason: 'new order pushed to the cook live',
      );

      final list = await cookOrders.forKitchen(kitchen.id);
      final mine = list.firstWhere((o) => o.id == a.id);
      expect(mine.customerName, isNotEmpty);
      expect(mine.note, 'بدون بصل');
      expect(mine.items.single.dishName, dish.name);

      await cookOrders.setStatus(a.id, OrderStatus.accepted);
      await cookOrders.setStatus(a.id, OrderStatus.ready);
      await cookOrders.setStatus(a.id, OrderStatus.pickedUp);
      expect((await custOrders.get(a.id)).status, OrderStatus.pickedUp);

      final b = await place(2);
      var left = (await kitchens.myDishes(kitchen.id))
          .firstWhere((d) => d.id == dish.id)
          .dayOf(todayLocal())!
          .portionsLeft;
      expect(left, 1);
      await cookOrders.setStatus(b.id, OrderStatus.rejected);
      left = (await kitchens.myDishes(kitchen.id))
          .firstWhere((d) => d.id == dish.id)
          .dayOf(todayLocal())!
          .portionsLeft;
      expect(left, 3, reason: 'declined order returns its portions');

      await sub.cancel();
    },
    skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase',
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
