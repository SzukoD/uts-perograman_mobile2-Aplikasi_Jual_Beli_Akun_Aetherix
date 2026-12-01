import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import '../models/app_notification.dart';
import '../models/cart_item.dart';
import '../models/chat_message.dart';
import '../models/order_model.dart';
import '../models/product.dart';
import '../models/profile.dart';
import '../models/review.dart';

/// Satu pintu untuk seluruh akses ke Supabase (Auth, Database, Storage, Realtime).
class SupabaseService {
  SupabaseService._();
  static final instance = SupabaseService._();

  SupabaseClient get client => Supabase.instance.client;
  User? get currentUser => client.auth.currentUser;
  String? get currentUserId => currentUser?.id;
  String get uid => currentUser!.id;

  // =================================================================== AUTH
  Future<AuthResponse> login(String email, String password) =>
      client.auth.signInWithPassword(email: email.trim(), password: password);

  Future<AuthResponse> register({
    required String email,
    required String password,
    required String fullName,
    required String phone,
    required String role,
    String? storeName,
  }) =>
      client.auth.signUp(
        email: email.trim(),
        password: password,
        emailRedirectTo: 'http://localhost:64773',
        data: {
          'full_name': fullName.trim(),
          'phone': phone.trim(),
          'role': role,
          if (storeName != null && storeName.trim().isNotEmpty)
            'store_name': storeName.trim(),
        },
      );
  Future<void> resendConfirmationEmail(String email) => client.auth.resend(
        type: OtpType.signup,
        email: email.trim(),
      );

  Future<void> resetPassword(String email) =>
      client.auth.resetPasswordForEmail(email.trim());

  Future<void> logout() => client.auth.signOut();

  // ================================================================ PROFILE
  /// Mengambil profil user. Jika akun auth sudah ada tapi baris `profiles`
  /// belum terbentuk (kasus akun lama sebelum trigger aktif), otomatis dibuatkan.
  Future<Profile?> fetchProfile([String? id]) async {
    final target = id ?? currentUserId;
    if (target == null) return null;

    var data =
        await client.from('profiles').select().eq('id', target).maybeSingle();

    if (data == null && target == currentUserId && currentUser != null) {
      final meta = currentUser!.userMetadata ?? {};
      final email = currentUser!.email ?? '';
      final fallbackName =
          (meta['full_name'] as String?)?.trim().isNotEmpty == true
              ? (meta['full_name'] as String).trim()
              : (email.contains('@') ? email.split('@').first : 'Gamer');
      final role = meta['role'] == 'seller' ? 'seller' : 'buyer';
      await client.from('profiles').upsert({
        'id': target,
        'full_name': fallbackName,
        'email': email,
        'phone': meta['phone'] as String?,
        'role': role,
        'store_name': meta['store_name'] as String?,
      });
      data =
          await client.from('profiles').select().eq('id', target).maybeSingle();
    }

    return data == null ? null : Profile.fromMap(data);
  }

  Future<Map<String, dynamic>?> fetchPublicProfile(String userId) async {
    final result = await client.rpc(
      'get_public_profiles',
      params: {
        'p_user_ids': [userId],
      },
    );

    final rows = result as List;
    if (rows.isEmpty) return null;

    return Map<String, dynamic>.from(rows.first as Map);
  }

  Future<void> updateProfile({
    required String fullName,
    String? phone,
    String? storeName,
  }) =>
      client.from('profiles').update({
        'full_name': fullName.trim(),
        'phone': phone?.trim(),
        if (storeName != null) 'store_name': storeName.trim(),
      }).eq('id', uid);

  // =============================================================== PRODUCTS
  static const _productCols =
      '*, profiles!products_seller_id_fkey(full_name, store_name, is_verified_seller)';

  // Mengambil profil publik penjual melalui RPC agar tidak bergantung
  // pada SELECT langsung tabel profiles yang dibatasi oleh RLS.
  Future<List<Map<String, dynamic>>> _attachSellerProfiles(
    List<dynamic> rows,
  ) async {
    final products =
        rows.map((r) => Map<String, dynamic>.from(r as Map)).toList();

    if (products.isEmpty) return products;

    final sellerIds = products
        .map((p) => p['seller_id']?.toString())
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();

    if (sellerIds.isEmpty) return products;

    final result = await client.rpc(
      'get_public_profiles',
      params: {'p_user_ids': sellerIds},
    );

    final profiles = <String, Map<String, dynamic>>{};

    for (final row in result as List) {
      final profile = Map<String, dynamic>.from(row as Map);
      final id = profile['id']?.toString();
      if (id != null) profiles[id] = profile;
    }

    for (final product in products) {
      final sellerId = product['seller_id']?.toString();
      product['profiles'] = sellerId == null ? null : profiles[sellerId];
    }

    return products;
  }

  Future<List<Product>> fetchProducts({
    String? category,
    String? game,
    String? query,
    String? sellerId,
    String sort = 'newest', // newest | price_asc | price_desc
    int? limit,
  }) async {
    var q = client.from('products').select('*');
    if (category != null && category.isNotEmpty) q = q.eq('category', category);
    if (game != null && game.isNotEmpty) q = q.ilike('game', '%$game%');
    if (sellerId != null) q = q.eq('seller_id', sellerId);
    if (query != null && query.trim().isNotEmpty) {
      final s = query.trim().replaceAll(',', ' ');
      q = q.or('title.ilike.%$s%,game.ilike.%$s%,description.ilike.%$s%');
    }
    final ordered = switch (sort) {
      'price_asc' => q.order('price', ascending: true),
      'price_desc' => q.order('price', ascending: false),
      _ => q.order('created_at', ascending: false),
    };
    final rows = limit != null ? await ordered.limit(limit) : await ordered;
    final products = await _attachSellerProfiles(rows as List);
    return products.map(Product.fromMap).toList();
  }

  /// Mengambil nama game unik dari produk yang tersimpan di database.
  Future<List<String>> fetchPopularGames() async {
    final rows = await client
        .from('products')
        .select('game')
        .not('game', 'is', null)
        .order('game', ascending: true);

    final uniqueGames = <String, String>{};

    for (final row in rows as List) {
      final rawGame = (row['game'] as String?)?.trim() ?? '';

      if (rawGame.isEmpty) continue;

      final key = rawGame.toLowerCase();

      uniqueGames.putIfAbsent(key, () => rawGame);
    }

    final games = uniqueGames.values.toList();

    games.sort(
      (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
    );

    return games;
  }

  Future<Product?> fetchProductById(String id) async {
    final row =
        await client.from('products').select('*').eq('id', id).maybeSingle();
    if (row == null) return null;

    final products = await _attachSellerProfiles([row]);
    if (products.isEmpty) return null;

    return Product.fromMap(products.first);
  }

  Future<void> addProduct(Map<String, dynamic> data) =>
      client.from('products').insert({...data, 'seller_id': uid});

  Future<void> updateProduct(String id, Map<String, dynamic> data) =>
      client.from('products').update(data).eq('id', id);

  Future<void> deleteProduct(String id) =>
      client.from('products').delete().eq('id', id);

  Future<String> uploadProductImage(Uint8List bytes, String filename) async {
    final ext =
        filename.contains('.') ? filename.split('.').last.toLowerCase() : 'jpg';
    final path = '$uid/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await client.storage.from('product-images').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(contentType: 'image/$ext', upsert: true),
        );
    return client.storage.from('product-images').getPublicUrl(path);
  }

  // =============================================================== WISHLIST
  Future<Set<String>> fetchWishlistIds() async {
    final rows =
        await client.from('wishlist').select('product_id').eq('user_id', uid);
    return (rows as List).map((r) => r['product_id'] as String).toSet();
  }

  Future<List<Product>> fetchWishlistProducts() async {
    final rows = await client
        .from('wishlist')
        .select('products($_productCols)')
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return (rows as List)
        .where((r) => r['products'] != null)
        .map((r) =>
            Product.fromMap(Map<String, dynamic>.from(r['products'] as Map)))
        .toList();
  }

  Future<void> addWishlist(String productId) async {
    try {
      await client.from('wishlist').insert({
        'user_id': uid,
        'product_id': productId,
      });
    } on PostgrestException catch (e) {
      debugPrint('=== WISHLIST ERROR ===');
      debugPrint('Code: ${e.code}');
      debugPrint('Message: ${e.message}');
      debugPrint('Details: ${e.details}');
      debugPrint('Hint: ${e.hint}');
      rethrow;
    } catch (e) {
      debugPrint('WISHLIST UNKNOWN ERROR: $e');
      rethrow;
    }
  }

  Future<void> removeWishlist(String productId) => client
      .from('wishlist')
      .delete()
      .eq('user_id', uid)
      .eq('product_id', productId);

  // =================================================================== CART
  Future<List<CartItem>> fetchCart() async {
    final rows = await client
        .from('cart_items')
        .select('id, qty, products($_productCols)')
        .eq('user_id', uid)
        .order('created_at', ascending: false);
    return (rows as List)
        .where((r) => r['products'] != null)
        .map((r) => CartItem.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> addToCart(String productId, [int qty = 1]) async {
    final existing = await client
        .from('cart_items')
        .select('id, qty')
        .eq('user_id', uid)
        .eq('product_id', productId)
        .maybeSingle();
    if (existing != null) {
      await client
          .from('cart_items')
          .update({'qty': (existing['qty'] as int) + qty}).eq(
              'id', existing['id'] as String);
    } else {
      await client
          .from('cart_items')
          .insert({'user_id': uid, 'product_id': productId, 'qty': qty});
    }
  }

  Future<void> setCartQty(String cartItemId, int qty) =>
      client.from('cart_items').update({'qty': qty}).eq('id', cartItemId);

  Future<void> removeCartItem(String cartItemId) =>
      client.from('cart_items').delete().eq('id', cartItemId);

  Future<void> clearCart() =>
      client.from('cart_items').delete().eq('user_id', uid);

  // ================================================================= ORDERS
  Future<void> placeOrders({
    required List<CartItem> items,
    required String paymentMethod,
    required Profile buyer,
  }) async {
    for (final item in items) {
      try {
        await client.from('orders').insert({
          'buyer_id': uid,
          'product_id': item.product.id,
          'product_title': item.product.title,
          'product_image': item.product.imageUrl,
          'qty': item.qty,
          'payment_method': paymentMethod,
          'buyer_name': buyer.displayName,
          'seller_name': item.product.sellerName,
        });
      } on PostgrestException catch (e) {
        debugPrint('=== CHECKOUT ERROR ===');
        debugPrint('Code: ${e.code}');
        debugPrint('Message: ${e.message}');
        debugPrint('Details: ${e.details}');
        debugPrint('Hint: ${e.hint}');
        rethrow;
      } catch (e) {
        debugPrint('CHECKOUT UNKNOWN ERROR: $e');
        rethrow;
      }
    }
  }

  Stream<List<OrderModel>> orderStream() => client
      .from('orders')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .map((rows) => rows.map(OrderModel.fromMap).toList());

  Future<void> updateOrderStatus(String orderId, String status) =>
      client.from('orders').update({'status': status}).eq('id', orderId);

  // ================================================================ REVIEWS
  Future<List<Review>> fetchProductReviews(String productId) async {
    final rows = await client
        .from('reviews')
        .select()
        .eq('product_id', productId)
        .order('created_at', ascending: false);
    return (rows as List)
        .map((r) => Review.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<Set<String>> fetchReviewedOrderIds() async {
    final rows = await client
        .from('reviews')
        .select('order_id')
        .eq('buyer_id', uid)
        .not('order_id', 'is', null);

    return (rows as List).map((r) => r['order_id']).whereType<String>().toSet();
  }

  Future<void> submitReview({
    required OrderModel order,
    required int rating,
    required String comment,
    required String buyerName,
  }) =>
      client.from('reviews').insert({
        'order_id': order.id,
        'product_id': order.productId.isEmpty ? null : order.productId,
        'seller_id': order.sellerId,
        'buyer_id': uid,
        'buyer_name': buyerName,
        'rating': rating,
        'comment': comment.trim(),
      });

  // =================================================================== CHAT
  Stream<List<ChatMessage>> messageStream(String partnerId) {
    final me = uid;
    return client
        .from('messages')
        .stream(primaryKey: ['id'])
        .order('created_at', ascending: true)
        .map((rows) => rows
            .map(ChatMessage.fromMap)
            .where((m) =>
                (m.senderId == me && m.receiverId == partnerId) ||
                (m.senderId == partnerId && m.receiverId == me))
            .toList());
  }

  Stream<List<Map<String, dynamic>>> allMessagesStream() =>
      client.from('messages').stream(primaryKey: ['id']);

  Future<void> sendMessage(String receiverId, String content) =>
      client.from('messages').insert({
        'sender_id': uid,
        'receiver_id': receiverId,
        'content': content.trim(),
      });

  Future<void> markConversationRead(String partnerId) => client
      .from('messages')
      .update({'is_read': true})
      .eq('sender_id', partnerId)
      .eq('receiver_id', uid)
      .eq('is_read', false);

  Future<List<Conversation>> fetchConversations() async {
    final me = uid;
    final rows = await client
        .from('messages')
        .select()
        .or('sender_id.eq.$me,receiver_id.eq.$me')
        .order('created_at', ascending: false);

    final msgs = (rows as List)
        .map((r) => ChatMessage.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
    if (msgs.isEmpty) return [];

    final latest = <String, ChatMessage>{};
    final unread = <String, int>{};
    for (final m in msgs) {
      final partner = m.senderId == me ? m.receiverId : m.senderId;
      latest.putIfAbsent(partner, () => m);
      if (m.receiverId == me && !m.isRead) {
        unread[partner] = (unread[partner] ?? 0) + 1;
      }
    }

    final profRows = await client.rpc(
      'get_public_profiles',
      params: {
        'p_user_ids': latest.keys.toList(),
      },
    );

    final profiles = <String, Map<String, dynamic>>{};

    for (final r in profRows as List) {
      final profile = Map<String, dynamic>.from(r as Map);
      profiles[profile['id'] as String] = profile;
    }

    return latest.entries.map((e) {
      final m = e.value;
      final profile = profiles[e.key];

      final role = (profile?['role'] ?? 'buyer').toString();
      final store = (profile?['store_name'] as String?)?.trim() ?? '';
      final fullName = (profile?['full_name'] as String?)?.trim() ?? '';

      final name = role == 'seller' && store.isNotEmpty
          ? store
          : fullName.isNotEmpty
              ? fullName
              : 'Pengguna';

      return Conversation(
        partnerId: e.key,
        partnerName: name,
        partnerRole: role,
        partnerVerified: profile?['is_verified_seller'] == true,
        lastMessage: m.content,
        lastTime: m.createdAt,
        unread: unread[e.key] ?? 0,
      );
    }).toList();
  }

  // ========================================================== NOTIFICATIONS
  Stream<List<AppNotification>> notificationStream() => client
      .from('notifications')
      .stream(primaryKey: ['id'])
      .eq('user_id', uid)
      .order('created_at', ascending: false)
      .map((rows) => rows.map(AppNotification.fromMap).toList());

  Future<void> markNotificationRead(String id) =>
      client.from('notifications').update({'is_read': true}).eq('id', id);

  Future<void> markAllNotificationsRead() => client
      .from('notifications')
      .update({'is_read': true})
      .eq('user_id', uid)
      .eq('is_read', false);

  // ================================================================== ADMIN
  Future<List<Profile>> fetchAllProfiles() async {
    final rows = await client
        .from('profiles')
        .select()
        .order('created_at', ascending: false);
    return (rows as List)
        .map((r) => Profile.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> adminSetVerifiedSeller(
    String userId,
    bool verified,
  ) async {
    await client.rpc(
      'admin_set_verified_seller',
      params: {
        'p_user_id': userId,
        'p_verified': verified,
      },
    );
  }

  Future<void> adminSetBanned(
    String userId,
    bool banned,
  ) async {
    await client.rpc(
      'admin_set_banned',
      params: {
        'p_user_id': userId,
        'p_banned': banned,
      },
    );
  }

  Future<List<OrderModel>> fetchAllOrders() async {
    final rows = await client
        .from('orders')
        .select()
        .order('created_at', ascending: false);
    return (rows as List)
        .map((r) => OrderModel.fromMap(Map<String, dynamic>.from(r as Map)))
        .toList();
  }
}
