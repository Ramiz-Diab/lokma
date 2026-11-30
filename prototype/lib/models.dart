import 'package:flutter/material.dart';

enum Tag {
  light,
  healthy,
  vegetarian,
  sweet,
  hearty,
  meat,
  chicken,
  traditional,
}

const tagLabels = {
  Tag.light: 'خفيف',
  Tag.healthy: 'صحي',
  Tag.vegetarian: 'نباتي',
  Tag.sweet: 'حلو',
  Tag.hearty: 'مشبع',
  Tag.meat: 'لحمة',
  Tag.chicken: 'جاج',
  Tag.traditional: 'أكلة بلدية',
};

enum Allergen { gluten, dairy, nuts, eggs, sesame, fish }

const allergenLabels = {
  Allergen.gluten: 'غلوتين (قمح)',
  Allergen.dairy: 'حليب ومشتقاته',
  Allergen.nuts: 'مكسرات',
  Allergen.eggs: 'بيض',
  Allergen.sesame: 'سمسم',
  Allergen.fish: 'سمك',
};

class Kitchen {
  final String id, name, cook, town, bio, emoji;
  final double rating, distanceKm;
  final int reviews;
  final bool delivers;
  const Kitchen({
    required this.id,
    required this.name,
    required this.cook,
    required this.town,
    required this.bio,
    required this.emoji,
    required this.rating,
    required this.reviews,
    required this.distanceKm,
    required this.delivers,
  });
}

class Dish {
  final String id, kitchenId, emoji;
  String name, description;
  int price, portionsLeft, tomorrowLeft, soldThisWeek;
  final Set<Tag> tags;
  Set<Allergen> allergens;
  bool allergensConfirmed;
  final Color color;
  final List<String> ingredients;

  Dish({
    required this.id,
    required this.kitchenId,
    required this.name,
    required this.description,
    required this.price,
    required this.portionsLeft,
    required this.tomorrowLeft,
    required this.tags,
    required this.allergens,
    required this.emoji,
    required this.color,
    required this.ingredients,
    this.allergensConfirmed = true,
    this.soldThisWeek = 0,
  });
}

enum OrderStatus { sent, accepted, ready, pickedUp, rejected }

const statusLabels = {
  OrderStatus.sent: 'انبعت، بستنّى المطبخ',
  OrderStatus.accepted: 'المطبخ قبل الطلب',
  OrderStatus.ready: 'جاهز للاستلام',
  OrderStatus.pickedUp: 'تم الاستلام',
  OrderStatus.rejected: 'المطبخ اعتذر',
};

class Order {
  final String id, customerName;
  final Dish dish;
  final int qty;
  final bool tomorrow, delivery;
  OrderStatus status;
  int? rating;

  Order({
    required this.id,
    required this.dish,
    required this.qty,
    required this.tomorrow,
    required this.delivery,
    required this.customerName,
    this.status = OrderStatus.sent,
  });

  static const deliveryFee = 10;
  int get total => dish.price * qty + (delivery ? deliveryFee : 0);
  String get dayLabel => tomorrow ? 'بكرة (حجز مسبق)' : 'اليوم';
}
