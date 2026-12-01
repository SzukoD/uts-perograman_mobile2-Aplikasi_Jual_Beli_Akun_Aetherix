import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

/// Kelola produk (Read, Update, Delete) milik penjual.
class SellerProductsScreen extends StatefulWidget {
  const SellerProductsScreen({super.key});

  @override
  State<SellerProductsScreen> createState() => _SellerProductsScreenState();
}

class _SellerProductsScreenState extends State<SellerProductsScreen> {
  late Future<List<Product>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<List<Product>> _load() => SupabaseService.instance
      .fetchProducts(sellerId: SupabaseService.instance.currentUserId);

  void _reload() => setState(() {
        _future = _load();
      });

  Future<void> _openForm([Product? p]) async {
    final changed = p == null
        ? await context.push<bool>('/seller/product/new')
        : await context.push<bool>('/seller/product/${p.id}/edit', extra: p);

    if (changed == true) _reload();
  }

  Future<void> _delete(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('"${p.title}" akan dihapus permanen.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Hapus',
                  style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await SupabaseService.instance.deleteProduct(p.id);
      if (mounted) showSnack(context, 'Produk dihapus');
      _reload();
    } catch (e) {
      if (mounted) {
        final msg = errMsg(e);
        showSnack(
            context,
            msg.contains('foreign key') || msg.contains('violates')
                ? 'Produk tidak bisa dihapus karena sudah pernah dipesan. Ubah stok menjadi 0 saja.'
                : msg,
            error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Produk Saya')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Product>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError)
            return ErrorState(error: snap.error!, onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return const EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'Belum ada produk',
                subtitle: 'Tekan tombol Tambah untuk mulai berjualan.');
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: list.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final p = list[i];
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppColors.outline.withOpacity(0.5))),
                  child: Row(children: [
                    ProductImage(
                        url: p.imageUrl, width: 72, height: 72, radius: 10),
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
                            Text('${p.typeBadge}  •  Stok ${p.stock}',
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 12)),
                            Text(rupiah(p.price),
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800)),
                          ]),
                    ),
                    Column(children: [
                      IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () => _openForm(p)),
                      IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.error),
                          onPressed: () => _delete(p)),
                    ]),
                  ]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
