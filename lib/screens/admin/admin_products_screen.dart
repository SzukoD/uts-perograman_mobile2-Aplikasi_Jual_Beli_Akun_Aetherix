import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

/// Admin: Moderasi & Takedown listing produk yang melanggar aturan.
class AdminProductsScreen extends StatefulWidget {
  const AdminProductsScreen({super.key});

  @override
  State<AdminProductsScreen> createState() => _AdminProductsScreenState();
}

class _AdminProductsScreenState extends State<AdminProductsScreen> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = SupabaseService.instance.fetchProducts();
  }

  void _reload() => setState(() {
        _future = SupabaseService.instance.fetchProducts();
      });

  Future<void> _takedown(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus Listing?'),
        content: Text('Takedown "${p.title}" milik ${p.sellerName}?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await SupabaseService.instance.deleteProduct(p.id);
      if (mounted) showSnack(context, 'Listing berhasil dihapus');
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Moderasi Produk')),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorState(error: snap.error!, onRetry: _reload);
          }
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return const EmptyState(
                icon: Icons.inventory_2_outlined, title: 'Belum ada produk');
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final p = list[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => context.push('/product/${p.id}', extra: p),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.outline.withOpacity(0.5)),
                    ),
                    child: Row(children: [
                      ProductImage(
                          url: p.imageUrl, width: 68, height: 68, radius: 10),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text('${p.sellerName}  •  ${p.game}',
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12)),
                              Text('${rupiah(p.price)}  •  Stok ${p.stock}',
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13)),
                            ]),
                      ),
                      IconButton(
                        tooltip: 'Takedown',
                        icon: const Icon(Icons.delete_outline,
                            color: AppColors.error),
                        onPressed: () => _takedown(p),
                      ),
                    ]),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
