import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/app.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';
import 'package:lokma/features/auth/auth_actions.dart';

void main() {
  group('normalizeEmail', () {
    test('accepts and lower-cases real addresses', () {
      expect(normalizeEmail('  Sami@Gmail.com '), 'sami@gmail.com');
      expect(normalizeEmail('a.b+c@walla.co.il'), 'a.b+c@walla.co.il');
    });
    test('rejects what is not an email', () {
      expect(normalizeEmail(''), isNull);
      expect(normalizeEmail('sami'), isNull);
      expect(normalizeEmail('sami@gmail'), isNull);
      expect(normalizeEmail('sa mi@gmail.com'), isNull);
      expect(normalizeEmail('050-1234567'), isNull);
    });
  });

  group('normalizeIsraeliMobile', () {
    test('accepts common local formats', () {
      expect(normalizeIsraeliMobile('050-1234567'), '+972501234567');
      expect(normalizeIsraeliMobile('0501234567'), '+972501234567');
      expect(normalizeIsraeliMobile('+972 50 123 4567'), '+972501234567');
      expect(normalizeIsraeliMobile('00972501234567'), '+972501234567');
    });
    test('accepts Arabic-Indic digits', () {
      expect(normalizeIsraeliMobile('٠٥٢٣٤٥٦٧٨٩'), '+972523456789');
    });
    test('rejects landlines and junk', () {
      expect(normalizeIsraeliMobile('04-6551234'), isNull);
      expect(normalizeIsraeliMobile('12345'), isNull);
      expect(normalizeIsraeliMobile(''), isNull);
    });
    test('display format', () {
      expect(displayIsraeliMobile('+972501234567'), '050-1234567');
    });
  });

  test('formatShekels', () {
    expect(formatShekels(4500), '45 ₪');
    expect(formatShekels(4550), '45.50 ₪');
    expect(formatShekels(5), '0.05 ₪');
  });

  group('server errors', () {
    test('parses codes and details', () {
      final e = LokmaError.parse('LOKMA_SOLD_OUT:abc-123:0');
      expect(e!.code, 'SOLD_OUT');
      expect(e.details, ['abc-123', '0']);
      expect(LokmaError.parse('LOKMA_BELOW_SOLD:3')!.details, ['3']);
      expect(LokmaError.parse('some other error'), isNull);
    });

    test('maps to translated messages', () async {
      final l = await AppLocalizations.delegate.load(const Locale('ar'));
      expect(
        friendlyError(
          FirebaseFunctionsException(
            code: 'failed-precondition',
            message: 'LOKMA_SOLD_OUT:x:0',
          ),
          l,
        ),
        l.errSoldOut,
      );
      expect(
        friendlyError(
          FirebaseFunctionsException(
            code: 'failed-precondition',
            message: 'LOKMA_BELOW_SOLD:4',
          ),
          l,
        ),
        l.errBelowSold('4'),
      );
      expect(friendlyError(Exception('weird'), l), l.errGeneric);
    });
  });

  test('a lost connection in the browser is a network error', () {
    bool net(String code, String message) => isNetworkError(
      FirebaseFunctionsException(code: code, message: message),
    );
    expect(net('internal', 'internal'), isTrue);
    expect(net('deadline-exceeded', 'deadline-exceeded'), isTrue);
    expect(net('unavailable', 'unavailable'), isTrue);
    expect(net('internal', 'INTERNAL'), isFalse, reason: 'a server crash');
    expect(net('failed-precondition', 'LOKMA_SOLD_OUT:x:0'), isFalse);
  });

  test('all three languages load', () async {
    for (final code in ['ar', 'he', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(code));
      expect(l.appName, isNotEmpty);
    }
  });

  testWidgets('unconfigured build shows a clear setup message', (tester) async {
    await tester.pumpWidget(const ConfigErrorApp());
    await tester.pumpAndSettle();
    expect(find.textContaining('Firebase'), findsOneWidget);
  });

  group('Firebase data', () {
    test('a dish reads its portions from the Firestore days map', () {
      final d = Dish.fromJson({
        'id': 'd1',
        'kitchen_id': 'k1',
        'name': 'مقلوبة',
        'price_agorot': 4500,
        'tags': ['chicken'],
        'allergens': ['tree_nuts'],
        'allergens_confirmed_at': '2026-12-14T08:00:00.000Z',
        'is_active': true,
        'days': {
          '2026-12-15': {'total': 5, 'left': 2},
          '2026-12-14': {'total': 3, 'left': 0},
        },
      });
      expect(d.days.map((x) => dbDate(x.day)), ['2026-12-14', '2026-12-15']);
      expect(d.dayOf(DateTime(2026, 12, 15))!.sold, 3);
      expect(d.allergens, {Allergen.treeNuts});
      expect(d.allergensConfirmed, isTrue);
    });

    test('an order reads the shape placeOrder returns', () {
      final o = LokmaOrder.fromJson({
        'id': 'o1',
        'number': 7,
        'customer_id': 'c1',
        'customer_name': 'سامي',
        'kitchen_id': 'k1',
        'kitchen_name': 'مطبخ أم جريس',
        'for_day': '2026-12-14',
        'fulfilment': 'pickup',
        'delivery_address': null,
        'note': '',
        'status': 'picked_up',
        'subtotal_agorot': 9000,
        'delivery_fee_agorot': 0,
        'total_agorot': 9000,
        'created_at': '2026-12-14T08:00:00.000Z',
        'items': [
          {
            'dish_id': 'd1',
            'dish_name': 'مقلوبة',
            'qty': 2,
            'unit_price_agorot': 4500,
          },
        ],
      });
      expect(o.kitchenName, 'مطبخ أم جريس');
      expect(o.status, OrderStatus.pickedUp);
      expect(o.items.single.qty, 2);
    });

    test('sign-in code errors are translated', () async {
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      FirebaseFunctionsException err(String m) =>
          FirebaseFunctionsException(code: 'failed-precondition', message: m);
      expect(codeError(err('LOKMA_CODE_WRONG:3'), l), l.otpWrongLeft(3));
      expect(codeError(err('LOKMA_CODE_LOCKED'), l), l.otpLocked);
      expect(codeError(err('LOKMA_TOO_SOON'), l), l.otpTooSoon);
      expect(codeError(err('LOKMA_BAD_EMAIL'), l), l.emailInvalid);
    });
  });
}
