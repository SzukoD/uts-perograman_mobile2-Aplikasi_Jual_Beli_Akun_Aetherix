class OrderModel {
  final String id;
  final String buyerId;
  final String sellerId;
  final String productId;
  final String productTitle;
  final String? productImage;
  final int price;
  final int qty;
  final int total;
  final String paymentMethod;
  final String status; // menunggu | diproses | selesai | dibatalkan
  final String buyerName;
  final String sellerName;
  final DateTime createdAt;

  const OrderModel({
    required this.id,
    required this.buyerId,
    required this.sellerId,
    required this.productId,
    required this.productTitle,
    required this.price,
    required this.qty,
    required this.total,
    required this.paymentMethod,
    required this.status,
    required this.buyerName,
    required this.sellerName,
    required this.createdAt,
    this.productImage,
  });

  String get code => 'ATX-${id.replaceAll('-', '').substring(0, 6).toUpperCase()}';

  static const statusLabels = <String, String>{
    'menunggu': 'Menunggu Konfirmasi',
    'diproses': 'Diproses',
    'selesai': 'Selesai',
    'dibatalkan': 'Dibatalkan',
  };

  String get statusLabel => statusLabels[status] ?? status;

  factory OrderModel.fromMap(Map<String, dynamic> m) => OrderModel(
        id: m['id'] as String,
        buyerId: m['buyer_id'] as String,
        sellerId: m['seller_id'] as String,
        productId: (m['product_id'] ?? '') as String,
        productTitle: (m['product_title'] ?? '') as String,
        productImage: m['product_image'] as String?,
        price: (m['price'] as num).toInt(),
        qty: (m['qty'] as num).toInt(),
        total: (m['total'] as num).toInt(),
        paymentMethod: (m['payment_method'] ?? '-') as String,
        status: (m['status'] ?? 'menunggu') as String,
        buyerName: (m['buyer_name'] ?? 'Pembeli') as String,
        sellerName: (m['seller_name'] ?? 'Penjual') as String,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}
