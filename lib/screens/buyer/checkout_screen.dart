import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/cart_item.dart';
import '../../providers/auth_provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class CheckoutScreen extends StatefulWidget {
  final List<CartItem> items;
  final bool fromCart;
  const CheckoutScreen({super.key, required this.items, required this.fromCart});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const _methods = <String, List<(String, IconData)>>{
    'Rekomendasi': [('QRIS', Icons.qr_code_2)],
    'E-Wallet': [
      ('DANA', Icons.account_balance_wallet_outlined),
      ('OVO', Icons.account_balance_wallet_outlined),
      ('GoPay', Icons.account_balance_wallet_outlined),
    ],
    'Transfer Bank': [
      ('Transfer Bank BCA', Icons.account_balance_outlined),
      ('Transfer Bank Mandiri', Icons.account_balance_outlined),
    ],
  };

  String? _method;
  bool _loading = false;

  int get _total => widget.items.fold(0, (s, i) => s + i.subtotal);

  Future<void> _pay() async {
    if (_method == null) {
      showSnack(context, 'Pilih metode pembayaran terlebih dahulu', error: true);
      return;
    }
    final buyer = context.read<AuthProvider>().profile;
    if (buyer == null) return;
    for (final i in widget.items) {
      if (i.qty > i.product.stock) {
        showSnack(context, 'Stok "${i.product.title}" tidak mencukupi', error: true);
        return;
      }
    }
    final cart = context.read<CartProvider>();
    setState(() => _loading = true);
    try {
      await SupabaseService.instance
          .placeOrders(items: widget.items, paymentMethod: _method!, buyer: buyer);
      if (widget.fromCart) await cart.clear();
      if (!mounted) return;
      final m = Uri.encodeComponent(_method!);
      context.pushReplacement('/payment-success?total=$_total&method=$m');
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Ringkasan Pesanan',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        for (final i in widget.items)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.outline.withOpacity(0.5))),
            child: Row(children: [
              ProductImage(url: i.product.imageUrl, width: 56, height: 56, radius: 8),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(i.product.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('${i.qty} x ${rupiah(i.product.price)}',
                    style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              ])),
              Text(rupiah(i.subtotal),
                  style: const TextStyle(fontWeight: FontWeight.w800)),
            ]),
          ),
        const SizedBox(height: 10),
        const Text('Pilih Metode Pembayaran',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
        for (final group in _methods.entries) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Text(group.key.toUpperCase(),
                style: const TextStyle(
                    fontSize: 11, color: AppColors.muted, fontWeight: FontWeight.w700)),
          ),
          for (final m in group.value)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: _method == m.$1 ? AppColors.primary : AppColors.outline,
                    width: _method == m.$1 ? 1.8 : 1),
              ),
              child: ListTile(
                leading: Icon(m.$2, color: AppColors.primary),
                title: Text(m.$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                trailing: Icon(
                    _method == m.$1 ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: AppColors.primary),
                onTap: () => setState(() => _method = m.$1),
              ),
            ),
        ],
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
              color: Colors.white, boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 8)]),
          child: Row(children: [
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Total Pembayaran',
                        style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    Text(rupiah(_total),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                  ]),
            ),
            SizedBox(
                width: 160,
                child: PrimaryButton(label: 'Bayar', loading: _loading, onPressed: _pay)),
          ]),
        ),
      ),
    );
  }
}
