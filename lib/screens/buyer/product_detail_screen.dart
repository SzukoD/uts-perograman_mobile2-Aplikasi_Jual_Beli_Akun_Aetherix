import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/cart_item.dart';
import '../../models/product.dart';
import '../../models/review.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../providers/wishlist_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class ProductDetailScreen extends StatefulWidget {
  final String productId;
  final Product? initialProduct;
  const ProductDetailScreen({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  Product? _product;
  bool _loadingProduct = false;
  bool _busy = false;
  late Future<List<Review>> _reviewsFuture;

  @override
  void initState() {
    super.initState();
    _product = widget.initialProduct;
    if (_product == null) _fetchProduct();
    _reviewsFuture =
        SupabaseService.instance.fetchProductReviews(widget.productId);
  }

  Future<void> _fetchProduct() async {
    setState(() => _loadingProduct = true);
    try {
      final p = await SupabaseService.instance.fetchProductById(widget.productId);
      if (mounted) setState(() => _product = p);
    } finally {
      if (mounted) setState(() => _loadingProduct = false);
    }
  }

  Future<void> _addToCart(Product p) async {
    setState(() => _busy = true);
    try {
      await context.read<CartProvider>().add(p.id);
      if (mounted) showSnack(context, 'Ditambahkan ke keranjang');
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _buyNow(Product p) {
    final item = CartItem(id: 'direct', qty: 1, product: p);
    context.push('/checkout?fromCart=false', extra: [item]);
  }

  void _chat(Product p) {
    final name = Uri.encodeComponent(p.sellerName);
    context.push('/chat/${p.sellerId}?name=$name', extra: p);
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProduct) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final p = _product;
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const EmptyState(
          icon: Icons.error_outline,
          title: 'Produk tidak ditemukan',
          subtitle: 'Produk mungkin sudah dihapus oleh penjual.',
        ),
      );
    }

    final auth = context.watch<AuthProvider>();
    final isOwner = auth.userId == p.sellerId;
    final isBuyer = auth.isBuyer;
    final wished = context.watch<WishlistProvider>().contains(p.id);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Produk'),
        actions: [
          if (isBuyer)
            IconButton(
              icon: Icon(wished ? Icons.favorite : Icons.favorite_border,
                  color: AppColors.secondary),
              onPressed: () async {
                try {
                  await context.read<WishlistProvider>().toggle(p.id);
                } catch (e) {
                  if (mounted) showSnack(context, errMsg(e), error: true);
                }
              },
            ),
        ],
      ),
      body: ListView(children: [
        AspectRatio(
            aspectRatio: 1.5,
            child: SizedBox.expand(child: ProductImage(url: p.imageUrl))),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 6, children: [
              _tag(p.typeBadge, AppColors.primary),
              if (p.game.isNotEmpty) _tag(p.game, AppColors.muted),
            ]),
            const SizedBox(height: 10),
            Text(p.title,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(rupiah(p.price),
                style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary)),
            const SizedBox(height: 6),
            Text(p.inStock ? 'Stok tersedia: ${p.stock}' : 'Stok habis',
                style: TextStyle(
                    color: p.inStock ? AppColors.success : AppColors.error,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 10),
            // Info Polimorfik OOP (Garansi Pengiriman & Estimasi Biaya Layanan)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.blush.withOpacity(0.35),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outline.withOpacity(0.6)),
              ),
              child: Row(children: [
                const Icon(Icons.verified_user_outlined,
                    color: AppColors.primary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.deliveryGuarantee,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w700)),
                        Text(
                            'Biaya proteksi layanan: ${rupiah(p.calculateServiceFee())}',
                            style: const TextStyle(
                                fontSize: 11, color: AppColors.muted)),
                      ]),
                ),
              ]),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.outline.withOpacity(0.5))),
              child: Row(children: [
                CircleAvatar(
                    backgroundColor: AppColors.blush,
                    child: Text(p.sellerName[0].toUpperCase(),
                        style: const TextStyle(
                            color: AppColors.primary, fontWeight: FontWeight.w800))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Row(children: [
                        Flexible(
                          child: Text(p.sellerName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        if (p.sellerVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified,
                              size: 16, color: AppColors.primary),
                        ],
                      ]),
                      Text(
                          p.sellerVerified
                              ? 'Penjual Terverifikasi'
                              : 'Penjual',
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12)),
                    ])),
                if (!isOwner)
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(80, 38)),
                    onPressed: () => _chat(p),
                    child: const Text('Chat'),
                  ),
              ]),
            ),
            const SizedBox(height: 16),
            const Text('Deskripsi Produk',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(p.description, style: const TextStyle(height: 1.5)),
            const SizedBox(height: 8),
            Text('Diposting ${dateLabel(p.createdAt)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 20),
            // Bagian Rating & Ulasan Pembeli
            FutureBuilder<List<Review>>(
              future: _reviewsFuture,
              builder: (context, snap) {
                final reviews = snap.data ?? [];
                final avg = reviews.isEmpty
                    ? 0.0
                    : reviews.fold<int>(0, (s, r) => s + r.rating) /
                        reviews.length;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Text('Ulasan Pembeli',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      const Spacer(),
                      if (reviews.isNotEmpty) ...[
                        const Icon(Icons.star,
                            size: 18, color: AppColors.warning),
                        const SizedBox(width: 4),
                        Text('${avg.toStringAsFixed(1)} (${reviews.length})',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ],
                    ]),
                    const SizedBox(height: 10),
                    if (reviews.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.outline.withOpacity(0.5)),
                        ),
                        child: const Text(
                            'Belum ada ulasan untuk produk ini.',
                            style:
                                TextStyle(color: AppColors.muted, fontSize: 13)),
                      )
                    else
                      for (final r in reviews)
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: AppColors.outline.withOpacity(0.5)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text(r.buyerName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13)),
                                const Spacer(),
                                for (var i = 0; i < 5; i++)
                                  Icon(
                                    i < r.rating
                                        ? Icons.star
                                        : Icons.star_border,
                                    size: 14,
                                    color: AppColors.warning,
                                  ),
                              ]),
                              if (r.comment.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(r.comment,
                                    style: const TextStyle(fontSize: 13)),
                              ],
                              const SizedBox(height: 4),
                              Text(dateLabel(r.createdAt),
                                  style: const TextStyle(
                                      fontSize: 11, color: AppColors.muted)),
                            ],
                          ),
                        ),
                  ],
                );
              },
            ),
          ]),
        ),
      ]),
      bottomNavigationBar: (isOwner || !isBuyer)
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(children: [
                  SizedBox(
                    width: 56,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(56, 50),
                          padding: EdgeInsets.zero),
                      onPressed: (_busy || !p.inStock) ? null : () => _addToCart(p),
                      child: const Icon(Icons.add_shopping_cart),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrimaryButton(
                        label: p.inStock ? 'Beli Sekarang' : 'Stok Habis',
                        onPressed: p.inStock ? () => _buyNow(p) : null),
                  ),
                ]),
              ),
            ),
    );
  }

  Widget _tag(String t, Color c) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: c.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
        child: Text(t,
            style: TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
      );
}
