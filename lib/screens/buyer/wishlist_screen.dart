import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../models/product.dart';
import '../../providers/wishlist_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class WishlistScreen extends StatefulWidget {
  const WishlistScreen({super.key});

  @override
  State<WishlistScreen> createState() => _WishlistScreenState();
}

class _WishlistScreenState extends State<WishlistScreen> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = SupabaseService.instance.fetchWishlistProducts();
  }

  @override
  Widget build(BuildContext context) {
    final ids = context.watch<WishlistProvider>().ids;
    return Scaffold(
      appBar: AppBar(title: const Text('Wishlist')),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorState(
                error: snap.error!,
                onRetry: () => setState(() {
                      _future = SupabaseService.instance.fetchWishlistProducts();
                    }));
          }
          final list = (snap.data ?? []).where((p) => ids.contains(p.id)).toList();
          if (list.isEmpty) {
            return const EmptyState(
                icon: Icons.favorite_border,
                title: 'Wishlist kosong',
                subtitle: 'Tekan ikon hati pada produk untuk menyimpannya.');
          }
          return Padding(
            padding: const EdgeInsets.only(top: 12),
            child: ProductGrid(
              products: list,
              onTap: (p) => context.push('/product/${p.id}', extra: p),
            ),
          );
        },
      ),
    );
  }
}
