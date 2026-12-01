import 'package:flutter/material.dart';

import '../services/supabase_service.dart';

class WishlistProvider extends ChangeNotifier {
  final _svc = SupabaseService.instance;
  String? _userId;
  Set<String> ids = {};

  bool contains(String productId) => ids.contains(productId);

  void setUser(String? id) {
    if (id == _userId) return;
    _userId = id;
    ids = {};
    if (id != null) Future.microtask(load);
  }

  Future<void> load() async {
    try {
      ids = await _svc.fetchWishlistIds();
    } catch (_) {
      ids = {};
    }
    notifyListeners();
  }

  Future<void> toggle(String productId) async {
    if (ids.contains(productId)) {
      await _svc.removeWishlist(productId);
      ids = {...ids}..remove(productId);
    } else {
      await _svc.addWishlist(productId);
      ids = {...ids, productId};
    }
    notifyListeners();
  }
}
