import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokma/app.dart';
import 'package:lokma/core/errors.dart';
import 'package:lokma/core/format.dart';
import 'package:lokma/l10n/app_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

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
          const PostgrestException(message: 'LOKMA_SOLD_OUT:x:0'),
          l,
        ),
        l.errSoldOut,
      );
      expect(
        friendlyError(
          const PostgrestException(message: 'LOKMA_BELOW_SOLD:4'),
          l,
        ),
        l.errBelowSold('4'),
      );
      expect(friendlyError(Exception('weird'), l), l.errGeneric);
    });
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
    expect(find.textContaining('SUPABASE_URL'), findsOneWidget);
  });
}
