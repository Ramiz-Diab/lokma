import 'package:supabase_flutter/supabase_flutter.dart';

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
    createdAt: DateTime.parse(j['created_at'] as String),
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
class SocialRepository {
  final SupabaseClient _db;
  SocialRepository(this._db);

  /// Live, ordered thread for an order (Realtime + RLS).
  Stream<List<ChatMessage>> messages(String orderId) => _db
      .from('messages')
      .stream(primaryKey: ['id'])
      .eq('order_id', orderId)
      .order('created_at')
      .map((rows) => rows.map(ChatMessage.fromJson).toList());

  Future<void> send(String orderId, String body) async {
    final text = body.trim();
    if (text.isEmpty) return;
    await _db.from('messages').insert({'order_id': orderId, 'body': text});
  }

  Future<Review?> reviewFor(String orderId) async {
    final row = await _db
        .from('reviews')
        .select('order_id, stars, comment, created_at')
        .eq('order_id', orderId)
        .maybeSingle();
    return row == null ? null : Review.fromJson(row);
  }

  Future<Review> submitReview(String orderId, int stars, String comment) async {
    final row = await _db.rpc(
      'submit_review',
      params: {
        'p_order_id': orderId,
        'p_stars': stars,
        'p_comment': comment.trim(),
      },
    );
    return Review.fromJson(row as Map<String, dynamic>);
  }

  /// Latest reviews of a kitchen, for the dish page. No customer identity is exposed.
  Future<List<Review>> kitchenReviews(String kitchenId, {int limit = 5}) async {
    final rows = await _db
        .from('reviews')
        .select('order_id, stars, comment, created_at')
        .eq('kitchen_id', kitchenId)
        .order('created_at', ascending: false)
        .limit(limit);
    return rows.map(Review.fromJson).toList();
  }
}
