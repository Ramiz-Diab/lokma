// Admin tools against the LOCAL Supabase stack.
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/admin.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'helpers.dart';

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'admin approves kitchens, handles reports, reads the monthly statement',
    () async {
      final cookDb = await loginTestUser('+972500000001', '111111');
      final custDb = await loginTestUser('+972500000002', '222222');
      final adminDb = await loginTestUser('+972500000009', '999999');
      final admin = AdminRepository(adminDb);
      final kitchens = KitchenRepository(cookDb);
      final kitchen = (await kitchens.myKitchen())!;

      // Customers are not admins.
      await expectLater(
        AdminRepository(custDb).overview(),
        throwsA(isA<PostgrestException>()),
      );

      final list = await admin.kitchens();
      final mine = list.firstWhere((k) => k.kitchen.id == kitchen.id);
      expect(
        mine.address,
        isNotNull,
        reason: 'admin sees the private address for vetting',
      );

      await admin.setKitchenStatus(kitchen.id, KitchenStatus.suspended);
      expect((await kitchens.myKitchen())!.status, KitchenStatus.suspended);
      await admin.setKitchenStatus(kitchen.id, KitchenStatus.approved);

      // An order, a report about it, and the admin resolving it.
      final dish = await kitchens.createDish(
        kitchen.id,
        DishInput(
          name: 'مسخن ${DateTime.now().millisecondsSinceEpoch}',
          description: '',
          ingredients: 'جاج، بصل، سماق، خبز',
          priceAgorot: 5000,
          tags: const {},
          allergens: const {Allergen.gluten},
          allergensConfirmed: true,
        ),
      );
      await kitchens.setPortions(dish.id, todayLocal(), 2);
      final order = await OrderRepository(custDb).place(
        kitchenId: kitchen.id,
        day: todayLocal(),
        fulfilment: Fulfilment.pickup,
        items: {dish.id: 1},
        idempotencyKey: const Uuid().v4(),
      );
      await AdminRepository(custDb)
          .report(order.id, ReportReason.late, 'تأخر نص ساعة');

      final open = await admin.reports();
      final rep = open.firstWhere((r) => r.orderId == order.id);
      expect(rep.reason, ReportReason.late);
      expect(rep.kitchenName, kitchen.name);
      await admin.resolve(rep.id, 'تم التواصل');
      expect((await admin.reports()).any((r) => r.id == rep.id), isFalse);
      expect(
        (await admin.reports(includeResolved: true))
            .any((r) => r.id == rep.id && r.resolved),
        isTrue,
      );

      final cookOrders = OrderRepository(cookDb);
      await cookOrders.setStatus(order.id, OrderStatus.accepted);
      await cookOrders.setStatus(order.id, OrderStatus.ready);
      await cookOrders.setStatus(order.id, OrderStatus.pickedUp);

      final st = await admin.statement(DateTime.now(), feeBps: 1000);
      final row = st.firstWhere((r) => r.kitchenId == kitchen.id);
      expect(row.completedOrders, greaterThan(0));
      expect(row.feeAgorot, (row.grossAgorot * 0.1).round());

      final o = await admin.overview();
      expect(o.approvedKitchens, greaterThan(0));
    },
    skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase',
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
