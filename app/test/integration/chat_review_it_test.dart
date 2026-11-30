// Chat + reviews against the LOCAL Supabase stack.
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/data/social.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'helpers.dart';

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'live chat between the two parties, then a review after pickup',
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
          name: 'فتوش ${DateTime.now().millisecondsSinceEpoch}',
          description: '',
          ingredients: 'خس، خبز',
          priceAgorot: 2600,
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

      final cookSocial = SocialRepository(cookDb);
      final custSocial = SocialRepository(custDb);

      final cookSees = <List<ChatMessage>>[];
      final sub = cookSocial.messages(order.id).listen(cookSees.add);
      await Future<void>.delayed(const Duration(seconds: 2));
      await custSocial.send(order.id, 'مرحبا، الساعة كم بيكون جاهز؟');
      for (var i = 0; i < 40 && !cookSees.any((l) => l.isNotEmpty); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      await sub.cancel();
      expect(
        cookSees.last.single.body,
        'مرحبا، الساعة كم بيكون جاهز؟',
        reason: 'cook received it live',
      );

      // A third person can't read or write this chat.
      final outsider = await loginTestUser('+972500000009', '999999');
      await expectLater(
        SocialRepository(outsider).send(order.id, 'hi'),
        throwsA(isA<PostgrestException>()),
      );

      await expectLater(
        custSocial.submitReview(order.id, 5, 'early'),
        throwsA(isA<PostgrestException>()),
        reason: 'no review before pickup',
      );

      final cookOrders = OrderRepository(cookDb);
      await cookOrders.setStatus(order.id, OrderStatus.accepted);
      await cookOrders.setStatus(order.id, OrderStatus.ready);
      await cookOrders.setStatus(order.id, OrderStatus.pickedUp);

      final r = await custSocial.submitReview(order.id, 5, 'طيب كتير 👌');
      expect(r.stars, 5);
      expect((await custSocial.reviewFor(order.id))!.comment, 'طيب كتير 👌');

      final guest = SocialRepository(
        SupabaseClient(Env.supabaseUrl, Env.supabaseAnonKey),
      );
      expect(
        (await guest.kitchenReviews(kitchen.id))
            .any((x) => x.comment == 'طيب كتير 👌'),
        isTrue,
        reason: 'reviews are public (without the author)',
      );
      expect((await kitchens.myKitchen())!.ratingCount, greaterThan(0));
    },
    skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase',
    timeout: const Timeout(Duration(minutes: 1)),
  );
}
