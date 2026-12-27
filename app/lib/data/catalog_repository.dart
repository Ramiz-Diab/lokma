import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:lokma/core/backend.dart';
import 'package:lokma/data/models.dart';
import 'package:lokma/data/orders.dart';

/// The public menu, kitchens and dishes, read straight from Firestore.
/// The rules only let anyone see approved kitchens and orderable dishes
/// (`is_public`: active, allergens confirmed, kitchen approved).
class CatalogRepository {
  final Backend _b;
  CatalogRepository(this._b);

  /// Approved kitchens by id (missing or hidden ones are left out).
  Future<Map<String, Kitchen>> _kitchens(Iterable<String> ids) async {
    final all = ids.toSet().toList();
    final out = <String, Kitchen>{};
    for (var i = 0; i < all.length; i += 30) {
      final snap = await _b.db
          .collection('kitchens')
          .where('status', isEqualTo: 'approved')
          .where(FieldPath.documentId, whereIn: all.skip(i).take(30).toList())
          .get();
      for (final d in snap.docs) {
        out[d.id] = Kitchen.fromJson(docJson(d));
      }
    }
    return out;
  }

  /// Orderable dishes with portions published for [day] (sold-out ones included, sorted last).
  Future<List<MenuItem>> menuFor(DateTime day) async {
    final snap = await _b.db
        .collection('dishes')
        .where('is_public', isEqualTo: true)
        .where('open_days', arrayContains: dbDate(day))
        .get();
    final dishes = snap.docs.map((d) => Dish.fromJson(docJson(d))).toList();
    final kitchens = await _kitchens(dishes.map((d) => d.kitchenId));
    final items = [
      for (final d in dishes)
        if (kitchens[d.kitchenId] != null) MenuItem(d, kitchens[d.kitchenId]!),
    ];
    items.sort((a, b) {
      final la = a.dish.dayOf(day)?.portionsLeft ?? 0;
      final lb = b.dish.dayOf(day)?.portionsLeft ?? 0;
      if ((la == 0) != (lb == 0)) return la == 0 ? 1 : -1;
      return b.kitchen.ratingAvg.compareTo(a.kitchen.ratingAvg);
    });
    return items;
  }

  /// One kitchen's public details (null if it isn't visible to this user).
  Future<Kitchen?> kitchen(String id) async {
    try {
      final snap = await _b.db.doc('kitchens/$id').get();
      return snap.exists ? Kitchen.fromJson(docJson(snap)) : null;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  /// One dish with its kitchen and the next 7 days of portions.
  Future<MenuItem?> dish(String dishId) async {
    final DocumentSnapshot<Map<String, dynamic>> snap;
    try {
      snap = await _b.db.doc('dishes/$dishId').get();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
    if (!snap.exists) return null;
    final d = Dish.fromJson(docJson(snap));
    final k = await kitchen(d.kitchenId);
    if (k == null) return null;
    final today = todayLocal();
    return MenuItem(d.withDays(d.days.where((x) => !x.day.isBefore(today))), k);
  }
}
