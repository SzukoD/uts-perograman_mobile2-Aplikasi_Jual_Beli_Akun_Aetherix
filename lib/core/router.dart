import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../models/cart_item.dart';
import '../models/product.dart';
import '../providers/auth_provider.dart';
import '../screens/auth/forgot_password_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/buyer/cart_screen.dart';
import '../screens/buyer/checkout_screen.dart';
import '../screens/buyer/explore_screen.dart';
import '../screens/buyer/payment_success_screen.dart';
import '../screens/buyer/product_detail_screen.dart';
import '../screens/buyer/wishlist_screen.dart';
import '../screens/main_shell.dart';
import '../screens/seller/product_form_screen.dart';
import '../screens/shared/chat_room_screen.dart';
import '../screens/shared/edit_profile_screen.dart';
import '../screens/shared/notifications_screen.dart';
import '../screens/splash_screen.dart';

GoRouter buildRouter(AuthProvider auth) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final isAuthRoute = loc == '/login' ||
          loc == '/register' ||
          loc == '/forgot-password';

      if (auth.initializing) {
        return loc == '/splash' ? null : '/splash';
      }

      if (!auth.isLoggedIn) {
        return isAuthRoute ? null : '/login';
      }

      if (loc == '/splash' || isAuthRoute) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/home',
        builder: (_, __) => const MainShell(),
      ),
      // Navigasi berparameter Query: /explore?category=...&game=...&q=...
      GoRoute(
        path: '/explore',
        builder: (_, state) => ExploreScreen(
          initialCategory: state.uri.queryParameters['category'],
          initialGame: state.uri.queryParameters['game'],
          initialQuery: state.uri.queryParameters['q'],
          showBack: true,
        ),
      ),
      // Navigasi berparameter Path: /product/:id
      GoRoute(
        path: '/product/:id',
        builder: (_, state) {
          final id = state.pathParameters['id']!;
          final extra = state.extra is Product ? state.extra as Product : null;
          return ProductDetailScreen(productId: id, initialProduct: extra);
        },
      ),
      GoRoute(
        path: '/cart',
        builder: (_, __) => const CartScreen(),
      ),
      GoRoute(
        path: '/checkout',
        builder: (_, state) {
          final items = state.extra is List<CartItem>
              ? state.extra as List<CartItem>
              : const <CartItem>[];
          final fromCart = state.uri.queryParameters['fromCart'] == 'true';
          return CheckoutScreen(items: items, fromCart: fromCart);
        },
      ),
      // Navigasi berparameter Query: /payment-success?total=...&method=...
      GoRoute(
        path: '/payment-success',
        builder: (_, state) {
          final total = int.tryParse(state.uri.queryParameters['total'] ?? '0') ?? 0;
          final method = state.uri.queryParameters['method'] ?? '-';
          return PaymentSuccessScreen(total: total, method: method);
        },
      ),
      GoRoute(
        path: '/wishlist',
        builder: (_, __) => const WishlistScreen(),
      ),
      // Navigasi berparameter Path + Query: /chat/:partnerId?name=...
      GoRoute(
        path: '/chat/:partnerId',
        builder: (_, state) {
          final partnerId = state.pathParameters['partnerId']!;
          final partnerName = state.uri.queryParameters['name'] ?? 'Pengguna';
          final product = state.extra is Product ? state.extra as Product : null;
          return ChatRoomScreen(
            partnerId: partnerId,
            partnerName: partnerName,
            product: product,
          );
        },
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (_, __) => const EditProfileScreen(),
      ),
      // Seller: Tambah & Edit Produk berparameter
      GoRoute(
        path: '/seller/product/new',
        builder: (_, __) => const ProductFormScreen(),
      ),
      GoRoute(
        path: '/seller/product/:id/edit',
        builder: (_, state) {
          final p = state.extra is Product ? state.extra as Product : null;
          return ProductFormScreen(product: p);
        },
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Halaman tidak ditemukan')),
      body: Center(
        child: FilledButton(
          onPressed: () => context.go('/home'),
          child: const Text('Kembali ke Beranda'),
        ),
      ),
    ),
  );
}
