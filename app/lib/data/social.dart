import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:lokma/core/backend.dart';

class ChatMessage {
  final String id;

  /// Null when the sender deleted their account.
  final String? senderId;
  final String body;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.body,
    required this.createdAt,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: j['id'] as String,
    senderId: j['sender_id'] as String?,
    body: j['body'] as String,
    createdAt: j['created_at'] == null
        ? DateTime.now()
        : DateTime.parse(j['created_at'] as String),
  );
}

class Review {
  final String orderId;
  final int stars;
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.orderId,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });

  factory Review.fromJson(Map<String, dynamic> j) => Review(
    orderId: j['order_id'] as String,
    stars: (j['stars'] as num).toInt(),
    comment: (j['comment'] as String?) ?? '',
    createdAt: DateTime.parse(j['created_at'] as String),
  );
}

/// Order chat (one thread per order, only the two parties) and reviews.
/// Messages are written straight to Firestore; firestore.rules checks the sender.
class SocialRepository {
  final Backend _b;
  SocialRepository(this._b);

  CollectionReference<Map<String, dynamic>> _thread(String orderId) =>
      _b.db.collection('orders/$orderId/messages');

  /// Live, ordered thread for an order.
  Stream<List<ChatMessage>> messages(String orderId) => _thread(orderId)
      .orderBy('created_at')
      .snapshots()
      .map((s) => s.docs.map((d) => ChatMessage.fromJson(docJson(d))).toList());

  Future<void> send(String orderId, String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    await _thread(orderId).add({
      'sender_id': _b.uid,
      'body': text,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Future<Review?> reviewFor(String orderId) async {
    final snap = await _b.db.doc('reviews/$orderId').get();
    return snap.exists
        ? Review.fromJson(docJson(snap, idField: 'order_id'))
        : null;
  }

  Future<Review> submitReview(String orderId, int stars, String comment) async {
    final row = await _b.call('submitReview', {
      'order_id': orderId,
      'stars': stars,
      'comment': comment.trim(),
    });
    return Review.fromJson(row as Map<String, dynamic>);
  }

  /// Latest reviews of a kitchen, for the dish page. No customer identity is stored.
  Future<List<Review>> kitchenReviews(String kitchenId, {int limit = 5}) async {
    final snap = await _b.db
        .collection('reviews')
        .where('kitchen_id', isEqualTo: kitchenId)
        .orderBy('created_at', descending: true)
        .limit(limit)
        .get();
    return snap.docs
        .map((d) => Review.fromJson(docJson(d, idField: 'order_id')))
        .toList();
  }
}
