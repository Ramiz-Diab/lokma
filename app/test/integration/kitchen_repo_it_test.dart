// Integration test for KitchenRepository against the LOCAL Supabase stack.
// Runs only when LOKMA_IT=1 (needs `npx supabase start`):
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/kitchen_repository.dart';
import 'package:lokma/data/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _pngB64 =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

Future<SupabaseClient> _login(String phone, String code) async {
  final c = SupabaseClient(Env.supabaseUrl, Env.supabaseAnonKey);
  await c.auth.signInWithOtp(phone: phone);
  await c.auth.verifyOTP(type: OtpType.sms, phone: phone, token: code);
  return c;
}

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test('cook creates kitchen, dish with photo, and sets portions', () async {
    final cook = await _login('+972500000001', '111111');
    final repo = KitchenRepository(cook);

    var kitchen = await repo.myKitchen();
    kitchen ??= await repo.createKitchen(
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
    expect((await repo.myPrivate(kitchen.id))!.address, isNotEmpty);

    final photo = await repo.uploadPhoto(
      kitchen.id,
      // 1x1 PNG
      base64Decode(_pngB64),
      'png',
    );
    expect(photo, startsWith('${kitchen.id}/'));

    final dish = await repo.createDish(
      kitchen.id,
      DishInput(
        name: 'فحص ${DateTime.now().millisecondsSinceEpoch}',
        description: 'وصف',
        ingredients: 'برغل، صنوبر',
        priceAgorot: 4500,
        tags: const {DishTag.meat},
        allergens: const {Allergen.gluten, Allergen.treeNuts},
        allergensConfirmed: true,
        photoPath: photo,
      ),
    );
    expect(dish.allergensConfirmed, isTrue);

    final day = await repo.setPortions(dish.id, todayLocal(), 6);
    expect(day.portionsLeft, 6);

    final dishes = await repo.myDishes(kitchen.id);
    final mine = dishes.firstWhere((d) => d.id == dish.id);
    expect(mine.dayOf(todayLocal())!.portionsTotal, 6);
    expect(mine.allergens, {Allergen.gluten, Allergen.treeNuts});

    // Changing allergens without confirming hides the dish again (server-side guard).
    await repo.updateDish(
      dish.id,
      const DishInput(
        name: 'فحص معدّل',
        description: '',
        ingredients: 'برغل',
        priceAgorot: 4500,
        tags: {},
        allergens: {Allergen.gluten},
        allergensConfirmed: false,
      ),
    );
    final after = (await repo.myDishes(kitchen.id))
        .firstWhere((d) => d.id == dish.id);
    expect(after.allergensConfirmed, isFalse);
  }, skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase');
}
