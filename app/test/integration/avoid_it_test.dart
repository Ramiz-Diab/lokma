// "What AI avoids for you" against the LOCAL Supabase stack.
//   LOKMA_IT=1 flutter test test/integration --dart-define-from-file=env.json
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/core/env.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/profile.dart';

import 'helpers.dart';

void main() {
  final enabled = Platform.environment['LOKMA_IT'] == '1' && Env.isConfigured;

  test(
    'a customer saves their avoid list and only they can see it',
    () async {
      final custDb = await loginTestUser('+972500000002', '222222');
      final cookDb = await loginTestUser('+972500000001', '111111');
      final me = custDb.auth.currentUser!.id;
      final repo = ProfileRepository(custDb);
      try {
        await repo.update(
          me,
          avoidAllergens: {Allergen.treeNuts, Allergen.dairy},
        );
        final p = (await repo.fetch(me))!;
        expect(p.avoidAllergens, {Allergen.treeNuts, Allergen.dairy});

        // The cook cannot read the customer's profile at all.
        expect(await ProfileRepository(cookDb).fetch(me), isNull);
      } finally {
        await repo.update(me, avoidAllergens: const {});
      }
      expect((await repo.fetch(me))!.avoidAllergens, isEmpty);
    },
    skip: enabled ? false : 'set LOKMA_IT=1 and run local Supabase',
  );
}
