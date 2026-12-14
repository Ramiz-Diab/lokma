/// Plain data models. Firestore documents use the same snake_case field names
/// (see firebase/functions/src and firestore.rules).
library;

enum KitchenStatus { pending, approved, suspended }

enum Allergen {
  gluten,
  dairy,
  eggs,
  fish,
  shellfish,
  peanuts,
  treeNuts('tree_nuts'),
  soy,
  sesame,
  celery,
  mustard,
  sulphites;

  final String? _db;
  const Allergen([this._db]);
  String get db => _db ?? name;
  static Allergen fromDb(String s) => values.firstWhere((a) => a.db == s);
}

enum DishTag {
  light,
  healthy,
  vegetarian,
  vegan,
  sweet,
  hearty,
  meat,
  chicken,
  fish,
  traditional,
  spicy;

  static DishTag fromDb(String s) => values.byName(s);
}

class Kitchen {
  final String id;

  /// Null once the owner deleted their account (the kitchen is then suspended).
  final String? ownerId;
  final String name;
  final String bio;
  final String town;
  final bool delivers;
  final int deliveryFeeAgorot;
  final KitchenStatus status;
  final double ratingAvg;
  final int ratingCount;
  final String? photoPath;

  /// Approximate point (about 100 m), used only for distance sorting.
  final double? approxLat;
  final double? approxLng;

  const Kitchen({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.bio,
    required this.town,
    required this.delivers,
    required this.deliveryFeeAgorot,
    required this.status,
    required this.ratingAvg,
    required this.ratingCount,
    this.photoPath,
    this.approxLat,
    this.approxLng,
  });

  factory Kitchen.fromJson(Map<String, dynamic> j) => Kitchen(
    id: j['id'] as String,
    ownerId: j['owner_id'] as String?,
    name: j['name'] as String,
    bio: (j['bio'] as String?) ?? '',
    town: j['town'] as String,
    delivers: (j['delivers'] as bool?) ?? false,
    deliveryFeeAgorot: (j['delivery_fee_agorot'] as num? ?? 0).toInt(),
    status: KitchenStatus.values.byName(j['status'] as String),
    ratingAvg: ((j['rating_avg'] as num?) ?? 0).toDouble(),
    ratingCount: (j['rating_count'] as num? ?? 0).toInt(),
    photoPath: j['photo_path'] as String?,
    approxLat: (j['approx_lat'] as num?)?.toDouble(),
    approxLng: (j['approx_lng'] as num?)?.toDouble(),
  );
}

class DishDay {
  final String dishId;
  final DateTime day;
  final int portionsTotal;
  final int portionsLeft;

  const DishDay({
    required this.dishId,
    required this.day,
    required this.portionsTotal,
    required this.portionsLeft,
  });

  int get sold => portionsTotal - portionsLeft;

  factory DishDay.fromJson(Map<String, dynamic> j) => DishDay(
    dishId: j['dish_id'] as String,
    day: DateTime.parse(j['day'] as String),
    portionsTotal: (j['portions_total'] as num).toInt(),
    portionsLeft: (j['portions_left'] as num).toInt(),
  );
}

class Dish {
  final String id;
  final String kitchenId;
  final String name;
  final String description;
  final String ingredients;
  final int priceAgorot;
  final Set<DishTag> tags;
  final Set<Allergen> allergens;
  final DateTime? allergensConfirmedAt;
  final String? photoPath;
  final bool isActive;
  final List<DishDay> days;

  const Dish({
    required this.id,
    required this.kitchenId,
    required this.name,
    required this.description,
    required this.ingredients,
    required this.priceAgorot,
    required this.tags,
    required this.allergens,
    required this.allergensConfirmedAt,
    required this.photoPath,
    required this.isActive,
    this.days = const [],
  });

  bool get allergensConfirmed => allergensConfirmedAt != null;

  Dish withDays(Iterable<DishDay> d) => Dish(
    id: id,
    kitchenId: kitchenId,
    name: name,
    description: description,
    ingredients: ingredients,
    priceAgorot: priceAgorot,
    tags: tags,
    allergens: allergens,
    allergensConfirmedAt: allergensConfirmedAt,
    photoPath: photoPath,
    isActive: isActive,
    days: d.toList(),
  );

  DishDay? dayOf(DateTime d) {
    for (final x in days) {
      final same =
          x.day.year == d.year && x.day.month == d.month && x.day.day == d.day;
      if (same) return x;
    }
    return null;
  }

  factory Dish.fromJson(Map<String, dynamic> j) => Dish(
    id: j['id'] as String,
    kitchenId: j['kitchen_id'] as String,
    name: j['name'] as String,
    description: (j['description'] as String?) ?? '',
    ingredients: (j['ingredients'] as String?) ?? '',
    priceAgorot: (j['price_agorot'] as num).toInt(),
    tags: ((j['tags'] as List?) ?? const [])
        .map((e) => DishTag.fromDb(e as String))
        .toSet(),
    allergens: ((j['allergens'] as List?) ?? const [])
        .map((e) => Allergen.fromDb(e as String))
        .toSet(),
    allergensConfirmedAt: j['allergens_confirmed_at'] == null
        ? null
        : DateTime.parse(j['allergens_confirmed_at'] as String),
    photoPath: j['photo_path'] as String?,
    isActive: (j['is_active'] as bool?) ?? true,
    days: _daysOf(j),
  );

  /// Portions per day: Firestore keeps them as `days: {"YYYY-MM-DD": {total, left}}`.
  static List<DishDay> _daysOf(Map<String, dynamic> j) {
    final map = j['days'];
    if (map is Map) {
      final out = [
        for (final e in map.entries)
          if (e.value is Map)
            DishDay(
              dishId: j['id'] as String,
              day: DateTime.parse(e.key as String),
              portionsTotal: ((e.value as Map)['total'] as num).toInt(),
              portionsLeft: ((e.value as Map)['left'] as num).toInt(),
            ),
      ];
      out.sort((a, b) => a.day.compareTo(b.day));
      return out;
    }
    return ((j['dish_days'] as List?) ?? const [])
        .map((e) => DishDay.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// Today's date in Israel (the server uses Asia/Jerusalem for "today").
/// Israel is UTC+2 / UTC+3 (summer); for day boundaries we approximate with the
/// device clock, and the server re-validates every order anyway.
DateTime todayLocal() {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day);
}

String dbDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
