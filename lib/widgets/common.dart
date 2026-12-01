import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/notif_provider.dart';
import '../providers/wishlist_provider.dart';

void showSnack(BuildContext context, String msg, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg),
    behavior: SnackBarBehavior.floating,
    backgroundColor: error ? AppColors.error : AppColors.dark,
  ));
}

class AetherixLogo extends StatelessWidget {
  final double size;
  final Color color;
  const AetherixLogo({super.key, this.size = 22, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.sports_esports, color: color, size: size + 2),
          const SizedBox(width: 6),
          Text('Aetherix',
              style: TextStyle(
                  color: color,
                  fontSize: size,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5)),
        ],
      );
}

class ProductImage extends StatelessWidget {
  final String? url;
  final double? height;
  final double? width;
  final double radius;
  const ProductImage(
      {super.key, this.url, this.height, this.width, this.radius = 0});

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      height: height,
      width: width,
      color: AppColors.blush,
      child: const Center(
          child: Icon(Icons.sports_esports, color: AppColors.primary, size: 36)),
    );
    final u = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (u == null || u.isEmpty)
          ? placeholder
          : Image.network(
              u,
              height: height,
              width: width,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => placeholder,
              loadingBuilder: (c, child, p) => p == null ? child : placeholder,
            ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  const PrimaryButton(
      {super.key,
      required this.label,
      required this.onPressed,
      this.loading = false,
      this.icon});

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Text(label),
              ]),
      );
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    Color c;
    switch (status) {
      case 'selesai':
        c = AppColors.success;
        break;
      case 'diproses':
        c = const Color(0xFF1830C2);
        break;
      case 'dibatalkan':
        c = AppColors.error;
        break;
      default:
        c = AppColors.warning;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: c.withOpacity(0.12), borderRadius: BorderRadius.circular(20)),
      child: Text(
        status == 'menunggu'
            ? 'Menunggu'
            : (status[0].toUpperCase() + status.substring(1)),
        style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const EmptyState(
      {super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 64, color: AppColors.outline),
            const SizedBox(height: 12),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            if (subtitle != null) ...[
              const SizedBox(height: 6),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.muted)),
            ],
          ]),
        ),
      );
}

class ErrorState extends StatelessWidget {
  final Object error;
  final VoidCallback onRetry;
  const ErrorState({super.key, required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off, size: 56, color: AppColors.outline),
            const SizedBox(height: 12),
            const Text('Gagal memuat data',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 6),
            Text(error.toString(),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 14),
            OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size(140, 42)),
                onPressed: onRetry,
                child: const Text('Coba Lagi')),
          ]),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
        child: Row(children: [
          Expanded(
              child: Text(title,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w800))),
          if (trailing != null) trailing!,
        ]),
      );
}

class NotifBell extends StatelessWidget {
  const NotifBell({super.key});

  @override
  Widget build(BuildContext context) {
    final n = context.watch<NotifProvider>().unread;
    return IconButton(
      tooltip: 'Notifikasi',
      onPressed: () => context.push('/notifications'),
      icon: Badge(
        label: Text('$n'),
        isLabelVisible: n > 0,
        child: const Icon(Icons.notifications_none),
      ),
    );
  }
}

class CartButton extends StatelessWidget {
  const CartButton({super.key});

  @override
  Widget build(BuildContext context) {
    final n = context.watch<CartProvider>().count;
    return IconButton(
      tooltip: 'Keranjang',
      onPressed: () => context.push('/cart'),
      icon: Badge(
        label: Text('$n'),
        isLabelVisible: n > 0,
        child: const Icon(Icons.shopping_cart_outlined),
      ),
    );
  }
}

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final wished = context.watch<WishlistProvider>().contains(product.id);
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.outline.withOpacity(0.5)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              AspectRatio(
                aspectRatio: 1.3,
                child: SizedBox.expand(child: ProductImage(url: product.imageUrl)),
              ),
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(product.typeBadge,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              Positioned(
                right: 4,
                top: 4,
                child: InkWell(
                  onTap: () async {
                    try {
                      await context.read<WishlistProvider>().toggle(product.id);
                    } catch (e) {
                      if (context.mounted) showSnack(context, 'Gagal: $e', error: true);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                        color: Colors.white, shape: BoxShape.circle),
                    child: Icon(wished ? Icons.favorite : Icons.favorite_border,
                        size: 18, color: AppColors.secondary),
                  ),
                ),
              ),
            ]),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600, height: 1.25)),
                      const Spacer(),
                      Text(product.inStock ? rupiah(product.price) : 'Stok habis',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: product.inStock
                                  ? AppColors.primary
                                  : AppColors.muted)),
                      Row(children: [
                        Expanded(
                          child: Text(product.sellerName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 11, color: AppColors.muted)),
                        ),
                        if (product.sellerVerified)
                          const Icon(Icons.verified,
                              size: 13, color: AppColors.primary),
                      ]),
                    ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Grid produk 2 kolom (dipakai beranda, jelajahi, wishlist).
class ProductGrid extends StatelessWidget {
  final List<Product> products;
  final void Function(Product) onTap;
  final bool shrink;
  const ProductGrid(
      {super.key, required this.products, required this.onTap, this.shrink = false});

  @override
  Widget build(BuildContext context) => GridView.builder(
        shrinkWrap: shrink,
        physics: shrink ? const NeverScrollableScrollPhysics() : null,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.66,
        ),
        itemCount: products.length,
        itemBuilder: (_, i) =>
            ProductCard(product: products[i], onTap: () => onTap(products[i])),
      );
}
