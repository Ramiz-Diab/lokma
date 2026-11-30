import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import 'models.dart';

class KitchenInput {
  final String name;
  final String bio;
  final String town;
  final bool delivers;
  final int deliveryFeeAgorot;
  final String address;
  final String pickupNotes;

  const KitchenInput({
    required this.name,
    required this.bio,
    required this.town,
    required this.delivers,
    required this.deliveryFeeAgorot,
    required this.address,
    required this.pickupNotes,
  });
}

class DishInput {
  final String name;
  final String description;
  final String ingredients;
  final int priceAgorot;
  final Set<DishTag> tags;
  final Set<Allergen> allergens;

  /// Must be true for the dish to be shown; the server stamps the time.
  final bool allergensConfirmed;
  final String? photoPath;
  final bool isActive;

  const DishInput({
    required this.name,
    required this.description,
    required this.ingredients,
    required this.priceAgorot,
    required this.tags,
    required this.allergens,
    required this.allergensConfirmed,
    this.photoPath,
    this.isActive = true,
  });

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'description': description.trim(),
    'ingredients': ingredients.trim(),
    'price_agorot': priceAgorot,
    'tags': tags.map((t) => t.name).toList(),
    'allergens': allergens.map((a) => a.db).toList(),
    // Any non-null value means "confirmed now"; the DB trigger sets the real timestamp.
    'allergens_confirmed_at': allergensConfirmed
        ? DateTime.now().toUtc().toIso8601String()
        : null,
    'photo_path': photoPath,
    'is_active': isActive,
  };
}

/// Everything the cook does with their own kitchen.
class KitchenRepository {
  final SupabaseClient _db;
  KitchenRepository(this._db);

  static const photosBucket = 'photos';

  String? get _uid => _db.auth.currentUser?.id;

  Future<Kitchen?> myKitchen() async {
    final uid = _uid;
    if (uid == null) return null;
    final row = await _db
        .from('kitchens')
        .select()
        .eq('owner_id', uid)
        .maybeSingle();
    return row == null ? null : Kitchen.fromJson(row);
  }

  Future<({String address, String pickupNotes})?> myPrivate(
    String kitchenId,
  ) async {
    final row = await _db
        .from('kitchen_private')
        .select()
        .eq('kitchen_id', kitchenId)
        .maybeSingle();
    if (row == null) return null;
    return (
      address: row['address'] as String,
      pickupNotes: row['pickup_notes'] as String,
    );
  }

  Future<Kitchen> createKitchen(KitchenInput k) async {
    final row = await _db
        .from('kitchens')
        .insert({
          'owner_id': _uid,
          'name': k.name.trim(),
          'bio': k.bio.trim(),
          'town': k.town,
          'delivers': k.delivers,
          'delivery_fee_agorot': k.delivers ? k.deliveryFeeAgorot : 0,
        })
        .select()
        .single();
    final kitchen = Kitchen.fromJson(row);
    await _db.from('kitchen_private').insert({
      'kitchen_id': kitchen.id,
      'address': k.address.trim(),
      'pickup_notes': k.pickupNotes.trim(),
    });
    return kitchen;
  }

  Future<void> updateKitchen(String kitchenId, KitchenInput k) async {
    await _db
        .from('kitchens')
        .update({
          'name': k.name.trim(),
          'bio': k.bio.trim(),
          'town': k.town,
          'delivers': k.delivers,
          'delivery_fee_agorot': k.delivers ? k.deliveryFeeAgorot : 0,
        })
        .eq('id', kitchenId);
    await _db.from('kitchen_private').upsert({
      'kitchen_id': kitchenId,
      'address': k.address.trim(),
      'pickup_notes': k.pickupNotes.trim(),
    });
  }

  /// The cook's dishes with their portions for today and the next 7 days.
  Future<List<Dish>> myDishes(String kitchenId) async {
    final from = dbDate(todayLocal().subtract(const Duration(days: 1)));
    final rows = await _db
        .from('dishes')
        .select('*, dish_days(*)')
        .eq('kitchen_id', kitchenId)
        .gte('dish_days.day', from)
        .order('created_at', ascending: false);
    return rows.map(Dish.fromJson).toList();
  }

  Future<Dish> createDish(String kitchenId, DishInput d) async {
    final row = await _db
        .from('dishes')
        .insert({'kitchen_id': kitchenId, ...d.toJson()})
        .select()
        .single();
    return Dish.fromJson(row);
  }

  Future<void> updateDish(String dishId, DishInput d) async {
    await _db.from('dishes').update(d.toJson()).eq('id', dishId);
  }

  Future<void> setActive(String dishId, bool active) async {
    await _db.from('dishes').update({'is_active': active}).eq('id', dishId);
  }

  Future<void> deleteDish(String dishId) async {
    await _db.from('dishes').delete().eq('id', dishId);
  }

  /// Sets how many portions the cook will make on [day]. Never below what's sold.
  Future<DishDay> setPortions(String dishId, DateTime day, int total) async {
    final row = await _db.rpc(
      'set_dish_day',
      params: {
        'p_dish_id': dishId,
        'p_day': dbDate(day),
        'p_portions_total': total,
      },
    );
    return DishDay.fromJson(row as Map<String, dynamic>);
  }

  /// Uploads a photo to `photos/{kitchenId}/{uuid}.{ext}` and returns its storage path.
  Future<String> uploadPhoto(
    String kitchenId,
    Uint8List bytes,
    String ext,
  ) async {
    final path = '$kitchenId/${const Uuid().v4()}.$ext';
    await _db.storage
        .from(photosBucket)
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );
    return path;
  }

  String publicPhotoUrl(String path) =>
      _db.storage.from(photosBucket).getPublicUrl(path);
}
