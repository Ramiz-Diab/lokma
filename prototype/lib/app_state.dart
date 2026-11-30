import 'package:flutter/foundation.dart';

import 'mock_data.dart';
import 'models.dart';

/// حالة التطبيق كلها بالذاكرة. نموذج أولي: ما في سيرفر ولا قاعدة بيانات.
class AppState extends ChangeNotifier {
  AppState._() {
    _seedCookOrders();
  }
  static final AppState instance = AppState._();

  /// "مطبخي" لما تفوت كصاحبة مطبخ
  static const myKitchenId = 'k1';

  final List<Kitchen> kitchens = List.of(mockKitchens);
  final List<Dish> dishes = buildMockDishes();
  final List<Order> customerOrders = [];
  final List<Order> cookOrders = [];

  /// ذوق الزبون (بالنسخة الحقيقية بيتعلّمه الـAI من طلباته)
  final Set<Tag> customerTaste = {Tag.traditional, Tag.chicken};
  int _nextId = 100;

  Kitchen kitchenOf(Dish d) => kitchens.firstWhere((k) => k.id == d.kitchenId);
  Kitchen get myKitchen => kitchens.firstWhere((k) => k.id == myKitchenId);
  List<Dish> get myDishes =>
      dishes.where((d) => d.kitchenId == myKitchenId).toList();

  /// بيرجّع رسالة خطأ إذا ما في كمية كفاية. ممنوع نبيع أكتر من المتوفّر.
  String? placeOrder(
    Dish dish,
    int qty, {
    required bool tomorrow,
    required bool delivery,
  }) {
    final left = tomorrow ? dish.tomorrowLeft : dish.portionsLeft;
    if (qty > left) return 'ما ضل غير $left صحون من هالطبق';
    if (tomorrow) {
      dish.tomorrowLeft -= qty;
    } else {
      dish.portionsLeft -= qty;
    }
    final order = Order(
      id: '${_nextId++}',
      dish: dish,
      qty: qty,
      tomorrow: tomorrow,
      delivery: delivery,
      customerName: 'زبون تجريبي',
    );
    customerOrders.insert(0, order);
    if (dish.kitchenId == myKitchenId) cookOrders.insert(0, order);
    for (final t in dish.tags) {
      if (t != Tag.light) customerTaste.add(t);
    }
    notifyListeners();
    return null;
  }

  void advance(Order o) {
    switch (o.status) {
      case OrderStatus.sent:
        o.status = OrderStatus.accepted;
      case OrderStatus.accepted:
        o.status = OrderStatus.ready;
      case OrderStatus.ready:
        o.status = OrderStatus.pickedUp;
        o.dish.soldThisWeek += o.qty;
      case OrderStatus.pickedUp:
      case OrderStatus.rejected:
        break;
    }
    notifyListeners();
  }

  void reject(Order o) {
    if (o.status != OrderStatus.sent) return;
    o.status = OrderStatus.rejected;
    // الكمية بترجع للمنيو
    if (o.tomorrow) {
      o.dish.tomorrowLeft += o.qty;
    } else {
      o.dish.portionsLeft += o.qty;
    }
    notifyListeners();
  }

  void rate(Order o, int stars) {
    o.rating = stars;
    notifyListeners();
  }

  void setPortions(Dish d, int n) {
    d.portionsLeft = n < 0 ? 0 : n;
    notifyListeners();
  }

  void addDish(Dish d) {
    dishes.insert(0, d);
    notifyListeners();
  }

  String newDishId() => 'new${_nextId++}';

  void _seedCookOrders() {
    final mine = myDishes;
    cookOrders.addAll([
      Order(
        id: '${_nextId++}',
        dish: mine[0],
        qty: 2,
        tomorrow: false,
        delivery: false,
        customerName: 'ليلى م.',
      ),
      Order(
        id: '${_nextId++}',
        dish: mine[1],
        qty: 1,
        tomorrow: true,
        delivery: true,
        customerName: 'سامي ح.',
        status: OrderStatus.accepted,
      ),
    ]);
  }
}
