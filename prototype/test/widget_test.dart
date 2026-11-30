import 'package:flutter_test/flutter_test.dart';
import 'package:lokma_prototype/app_state.dart';
import 'package:lokma_prototype/main.dart';
import 'package:lokma_prototype/mock_ai.dart';
import 'package:lokma_prototype/models.dart';

void main() {
  testWidgets('شاشة البداية بتبين الدورين', (tester) async {
    await tester.pumpWidget(const LokmaApp());
    expect(find.text('لُقمة'), findsOneWidget);
    expect(find.text('بدي أطلب أكل'), findsOneWidget);
    expect(find.text('أنا بطبخ وببيع'), findsOneWidget);
  });

  test('البحث بيفهم السعر والكلمات', () {
    final it = MockAi.parse('بدي إشي خفيف وصحي بأقل من ٤٠ شيكل');
    expect(it.maxPrice, 40);
    expect(it.tags, containsAll([Tag.light, Tag.healthy]));
    final s = AppState.instance;
    final r = MockAi.search(it, s.dishes, (d) => s.kitchenOf(d).rating);
    expect(r, isNotEmpty);
    expect(r.every((x) => x.dish.price <= 40), isTrue);
  });

  test('ممنوع نبيع أكتر من الكمية المتوفّرة', () {
    final s = AppState.instance;
    final d = s.dishes.first;
    final err = s.placeOrder(
      d,
      d.portionsLeft + 1,
      tomorrow: false,
      delivery: false,
    );
    expect(err, isNotNull);
  });

  test('بدون مكسرات بيشيل الأطباق اللي فيها مكسرات', () {
    final it = MockAi.parse('حلو بدون مكسرات');
    final s = AppState.instance;
    final r = MockAi.search(it, s.dishes, (d) => s.kitchenOf(d).rating);
    expect(r.any((x) => x.dish.allergens.contains(Allergen.nuts)), isFalse);
  });
}
