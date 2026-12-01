import 'product.dart';

class CartItem {
  final String id;
  final int qty;
  final Product product;

  const CartItem({required this.id, required this.qty, required this.product});

  int get subtotal => product.price * qty;

  factory CartItem.fromMap(Map<String, dynamic> m) => CartItem(
        id: m['id'] as String,
        qty: (m['qty'] as num).toInt(),
        product: Product.fromMap(Map<String, dynamic>.from(m['products'] as Map)),
      );
}
