import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:http/http.dart' as http;
import 'package:uuid/uuid.dart';

import 'package:lokma/core/backend.dart';
import 'package:lokma/data/models.dart';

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

  /// What the saveDish function takes. The server stamps the allergen
  /// confirmation time; unconfirmed dishes stay hidden from customers.
  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'description': description.trim(),
    'ingredients': ingredients.trim(),
    'price_agorot': priceAgorot,
    'tags': tags.map((t) => t.name).toList(),
    'allergens': allergens.map((a) => a.db).toList(),
    'allergens_confirmed': allergensConfirmed,
    'photo_path': photoPath,
    'is_active': isActive,
  };
}

/// Everything the cook does with their own kitchen. Reads come straight from
/// Firestore (the rules let a cook see all of their own data); every write goes
/// through a Cloud Function, which checks ownership and the business rules.
/// A kitchen's id is its owner's user id.
class KitchenRepository {
  final Backend _b;
  KitchenRepository(this._b);

  Future<Kitchen?> myKitchen() async {
    final uid = _b.uid;
    if (uid == null) return null;
    final snap = await _b.db.doc('kitchens/$uid').get();
    return snap.exists ? Kitchen.fromJson(docJson(snap)) : null;
  }

  Future<({String address, String pickupNotes})?> myPrivate(
    String kitchenId,
  ) async {
    final snap = await _b.db.doc('kitchens/$kitchenId/private/info').get();
    final row = snap.data();
    if (row == null) return null;
    return (
      address: (row['address'] as String?) ?? '',
      pickupNotes: (row['pickup_notes'] as String?) ?? '',
    );
  }

  Map<String, dynamic> _kitchenJson(KitchenInput k) => {
    'name': k.name.trim(),
    'bio': k.bio.trim(),
    'town': k.town,
    'delivers': k.delivers,
    'delivery_fee_agorot': k.delivers ? k.deliveryFeeAgorot : 0,
    'address': k.address.trim(),
    'pickup_notes': k.pickupNotes.trim(),
  };

  /// Opens the cook's kitchen. It starts as pending until an admin approves it.
  Future<Kitchen> createKitchen(KitchenInput k) async {
    await _b.call('saveKitchen', _kitchenJson(k));
    return (await myKitchen())!;
  }

  Future<void> updateKitchen(String kitchenId, KitchenInput k) async {
    await _b.call('saveKitchen', _kitchenJson(k));
  }

  /// The cook's dishes, newest first, with their portions per day.
  Future<List<Dish>> myDishes(String kitchenId) async {
    final snap = await _b.db
        .collection('dishes')
        .where('kitchen_id', isEqualTo: kitchenId)
        .orderBy('created_at', descending: true)
        .get();
    final from = todayLocal().subtract(const Duration(days: 1));
    return snap.docs.map((d) {
      final dish = Dish.fromJson(docJson(d));
      return dish.withDays(dish.days.where((x) => !x.day.isBefore(from)));
    }).toList();
  }

  Future<Dish> createDish(String kitchenId, DishInput d) async {
    final r = await _b.call('saveDish', d.toJson());
    final snap = await _b.db.doc('dishes/${r['id']}').get();
    return Dish.fromJson(docJson(snap));
  }

  Future<void> updateDish(String dishId, DishInput d) async {
    await _b.call('saveDish', {'dish_id': dishId, ...d.toJson()});
  }

  Future<void> setActive(String dishId, bool active) async {
    await _b.call('setDishActive', {'dish_id': dishId, 'active': active});
  }

  /// Deletes a dish. One that was already ordered is only hidden: returns true then.
  Future<bool> deleteDish(String dishId) async {
    final r = await _b.call('deleteDish', {'dish_id': dishId});
    return r is Map && r['hidden'] == true;
  }

  /// Sets how many portions the cook will make on [day]. Never below what's sold.
  Future<DishDay> setPortions(String dishId, DateTime day, int total) async {
    final r = await _b.call('setDishDay', {
      'dish_id': dishId,
      'day': dbDate(day),
      'portions_total': total,
    });
    return DishDay.fromJson(r as Map<String, dynamic>);
  }

  /// Uploads a photo and returns its path (`{kitchenId}/{id}`), which the dish
  /// then stores. Production: Cloudinary, with a signed ticket from the server
  /// that only allows the cook's own folder. Locally: the Storage emulator.
  Future<String> uploadPhoto(
    String kitchenId,
    Uint8List bytes,
    String ext,
  ) async {
    if (_b.usesCloudinary) return _uploadToCloudinary(bytes, ext);
    final path = '$kitchenId/${const Uuid().v4()}.$ext';
    await _b.storage
        .ref('photos/$path')
        .putData(
          bytes,
          SettableMetadata(
            contentType: ext == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );
    return path;
  }

  Future<String> _uploadToCloudinary(Uint8List bytes, String ext) async {
    final t = await _b.call('photoUploadTicket') as Map<String, dynamic>;
    final req =
        http.MultipartRequest('POST', Uri.parse(t['upload_url'] as String))
          ..fields.addAll({
            for (final e in (t['fields'] as Map<String, dynamic>).entries)
              e.key: '${e.value}',
          })
          ..files.add(
            http.MultipartFile.fromBytes('file', bytes, filename: 'photo.$ext'),
          );
    final res = await _b.httpClient.send(req);
    final body = await res.stream.bytesToString();
    if (res.statusCode != 200) {
      throw Exception('photo upload failed (${res.statusCode}): $body');
    }
    return t['path'] as String;
  }

  String publicPhotoUrl(String path) => _b.photoUrl(path);
}
