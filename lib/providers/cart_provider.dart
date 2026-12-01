import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../services/supabase_service.dart';

class CartProvider extends ChangeNotifier {
  final _svc = SupabaseService.instance;
  String? _userId;
  List<CartItem> items = [];
  bool loading = false;

  int get count => items.fold(0, (s, i) => s + i.qty);
  int get total => items.fold(0, (s, i) => s + i.subtotal);

  void setUser(String? id) {
    if (id == _userId) return;
    _userId = id;
    items = [];
    if (id != null) Future.microtask(load);
  }

  Future<void> load() async {
    if (_userId == null) return;
    loading = true;
    notifyListeners();
    try {
      items = await _svc.fetchCart();
    } catch (_) {
      items = [];
    }
    loading = false;
    notifyListeners();
  }

  Future<void> add(String productId, {int qty = 1}) async {
    await _svc.addToCart(productId, qty);
    await load();
  }

  Future<void> changeQty(CartItem item, int qty) async {
    if (qty < 1) return;
    if (qty > item.product.stock) {
      throw Exception('Stok hanya tersisa ${item.product.stock}');
    }
    await _svc.setCartQty(item.id, qty);
    await load();
  }

  Future<void> remove(CartItem item) async {
    await _svc.removeCartItem(item.id);
    await load();
  }

  Future<void> clear() async {
    await _svc.clearCart();
    items = [];
    notifyListeners();
  }
}
