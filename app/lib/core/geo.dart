import 'dart:math' as math;

import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

/// Launch-area towns with an approximate centre point (lat, lng).
/// The customer's town stands in for their location (PRD FR-7: without a
/// location permission the customer picks a town and distances use it).
const townCentres = <String, (double, double)>{
  'الناصرة': (32.699, 35.303),
  'نوف هجليل': (32.707, 35.327),
  'الرينة': (32.718, 35.308),
  'كفر كنا': (32.747, 35.342),
  'يافة الناصرة': (32.689, 35.277),
  'إكسال': (32.682, 35.322),
  'المشهد': (32.737, 35.326),
  'عين ماهل': (32.720, 35.350),
  'دبورية': (32.692, 35.371),
};

/// The towns a profile or kitchen can pick, in display order.
final launchTowns = townCentres.keys.toList(growable: false);

/// Default search radius and the wider one offered when nothing is near (FR-7).
const defaultRadiusKm = 10.0;
const widerRadiusKm = 25.0;

/// Great-circle distance in kilometres.
double kmBetween((double, double) a, (double, double) b) {
  const r = 6371.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(b.$1 - a.$1);
  final dLng = rad(b.$2 - a.$2);
  final h =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(a.$1)) *
          math.cos(rad(b.$1)) *
          math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(h.toDouble()));
}

/// Where a kitchen is: its saved approximate point, else its town's centre.
(double, double)? kitchenPoint(Kitchen k) {
  if (k.approxLat != null && k.approxLng != null) {
    return (k.approxLat!, k.approxLng!);
  }
  return townCentres[k.town];
}

/// Distance from [town] to [k], or null when either place is unknown.
double? kitchenDistanceKm(Kitchen k, String? town) {
  final from = town == null ? null : townCentres[town];
  final to = kitchenPoint(k);
  if (from == null || to == null) return null;
  return kmBetween(from, to);
}

/// A kitchen that has dishes on the chosen day, as listed on the home screen.
class NearbyKitchen {
  final Kitchen kitchen;
  final double? distanceKm;

  /// Dishes this kitchen offers that day that still have portions.
  final int dishesAvailable;
  const NearbyKitchen(this.kitchen, this.distanceKm, this.dishesAvailable);
}

/// Kitchens with something left to order on [day], nearest first (FR-7).
/// With a known [town], kitchens farther than [radiusKm] are left out; with no
/// town every kitchen is listed, best rated first. [keep] applies the same
/// filters as the menu (category, price), so a kitchen shows only if at least
/// one of its dishes passes them.
List<NearbyKitchen> nearbyKitchens(
  List<MenuItem> menu,
  DateTime day, {
  String? town,
  double radiusKm = defaultRadiusKm,
  bool Function(MenuItem)? keep,
}) {
  final byKitchen = <String, (Kitchen, int)>{};
  for (final m in menu) {
    if ((m.dish.dayOf(day)?.portionsLeft ?? 0) <= 0) continue;
    if (keep != null && !keep(m)) continue;
    final prev = byKitchen[m.kitchen.id];
    byKitchen[m.kitchen.id] = (m.kitchen, (prev?.$2 ?? 0) + 1);
  }
  final out = <NearbyKitchen>[];
  for (final (k, n) in byKitchen.values) {
    final km = kitchenDistanceKm(k, town);
    if (km != null && km > radiusKm) continue;
    out.add(NearbyKitchen(k, km, n));
  }
  out.sort((a, b) {
    final da = a.distanceKm, db = b.distanceKm;
    if (da != null && db != null && da != db) return da.compareTo(db);
    if ((da == null) != (db == null)) return da == null ? 1 : -1;
    return b.kitchen.ratingAvg.compareTo(a.kitchen.ratingAvg);
  });
  return out;
}

/// "1.2" for distances under 10 km, "12" above.
String formatKm(double km) =>
    km < 10 ? km.toStringAsFixed(1) : km.round().toString();
