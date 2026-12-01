import 'base_entity.dart';

class Review extends BaseEntity {
  final String orderId;
  final String? productId;
  final String sellerId;
  final String buyerId;
  final String buyerName;
  final int rating;
  final String comment;

  const Review({
    required super.id,
    required this.orderId,
    required this.sellerId,
    required this.buyerId,
    required this.buyerName,
    required this.rating,
    required this.comment,
    required super.createdAt,
    this.productId,
  });

  @override
  Map<String, dynamic> toMap() => {
        'order_id': orderId,
        'product_id': productId,
        'seller_id': sellerId,
        'buyer_id': buyerId,
        'buyer_name': buyerName,
        'rating': rating,
        'comment': comment,
      };

  factory Review.fromMap(Map<String, dynamic> m) => Review(
        id: m['id'] as String,
        orderId: m['order_id'] as String,
        productId: m['product_id'] as String?,
        sellerId: m['seller_id'] as String,
        buyerId: m['buyer_id'] as String,
        buyerName: (m['buyer_name'] ?? 'Pembeli') as String,
        rating: (m['rating'] as num).toInt(),
        comment: (m['comment'] ?? '') as String,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
