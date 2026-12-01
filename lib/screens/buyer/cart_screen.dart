import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/cart_provider.dart';
import '../../widgets/common.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      body: cart.loading && cart.items.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : cart.items.isEmpty
              ? const EmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Keranjang masih kosong',
                  subtitle: 'Tambahkan produk dari beranda atau halaman detail.')
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: cart.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    final item = cart.items[i];
                    return Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                              color: AppColors.outline.withOpacity(0.5))),
                      child: Row(children: [
                        ProductImage(
                            url: item.product.imageUrl,
                            width: 72,
                            height: 72,
                            radius: 10),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.product.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(rupiah(item.product.price),
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w800)),
                                Row(children: [
                                  _qtyBtn(context, Icons.remove,
                                      () => cart.changeQty(item, item.qty - 1)),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Text('${item.qty}',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w700)),
                                  ),
                                  _qtyBtn(context, Icons.add,
                                      () => cart.changeQty(item, item.qty + 1)),
                                ]),
                              ]),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.error),
                          onPressed: () async {
                            try {
                              await cart.remove(item);
                            } catch (e) {
                              if (context.mounted) showSnack(context, errMsg(e), error: true);
                            }
                          },
                        ),
                      ]),
                    );
                  },
                ),
      bottomNavigationBar: cart.items.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(color: Colors.white, boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 8)
                ]),
                child: Row(children: [
                  Expanded(
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Pembayaran',
                              style: TextStyle(color: AppColors.muted, fontSize: 12)),
                          Text(rupiah(cart.total),
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary)),
                        ]),
                  ),
                  SizedBox(
                    width: 160,
                    child: PrimaryButton(
                      label: 'Checkout',
                      onPressed: () => context.push('/checkout?fromCart=true',
                          extra: List.of(cart.items)),
                    ),
                  ),
                ]),
              ),
            ),
    );
  }

  Widget _qtyBtn(BuildContext context, IconData icon, Future<void> Function() onTap) =>
      InkWell(
        onTap: () async {
          try {
            await onTap();
          } catch (e) {
            if (context.mounted) showSnack(context, errMsg(e), error: true);
          }
        },
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
              border: Border.all(color: AppColors.outline),
              borderRadius: BorderRadius.circular(8)),
          child: Icon(icon, size: 16),
        ),
      );
}
