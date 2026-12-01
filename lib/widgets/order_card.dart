import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../core/errors.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/order_model.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import 'common.dart';

/// Kartu pesanan dengan tracking status + aksi sesuai peran + tombol Beri Rating.
class OrderCard extends StatefulWidget {
  final OrderModel order;
  final bool asSeller;
  final bool hasReviewed;
  final VoidCallback? onReviewed;

  const OrderCard({
    super.key,
    required this.order,
    required this.asSeller,
    this.hasReviewed = false,
    this.onReviewed,
  });

  @override
  State<OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<OrderCard> {
  bool _busy = false;
  late bool _reviewed = widget.hasReviewed;

  OrderModel get o => widget.order;

  @override
  void didUpdateWidget(covariant OrderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasReviewed != oldWidget.hasReviewed) {
      _reviewed = widget.hasReviewed;
    }
  }

  Future<void> _setStatus(String status, {String? confirm}) async {
    if (confirm != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Konfirmasi'),
          content: Text(confirm),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Tidak')),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Ya')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _busy = true);
    try {
      await SupabaseService.instance.updateOrderStatus(o.id, status);
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openRatingDialog() async {
    int stars = 5;
    final commentCtrl = TextEditingController();
    final submitted = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, setDialog) => AlertDialog(
          title: const Text('Beri Rating & Ulasan'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(o.productTitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final val = i + 1;
                return IconButton(
                  onPressed: () => setDialog(() => stars = val),
                  icon: Icon(
                    val <= stars ? Icons.star : Icons.star_border,
                    color: AppColors.warning,
                    size: 32,
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Tulis pengalaman transaksimu...',
              ),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(c, false),
                child: const Text('Batal')),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(90, 40)),
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Kirim'),
            ),
          ],
        ),
      ),
    );
    if (submitted != true || !mounted) return;

    setState(() => _busy = true);
    try {
      final buyerName =
          context.read<AuthProvider>().profile?.displayName ?? o.buyerName;
      await SupabaseService.instance.submitReview(
        order: o,
        rating: stars,
        comment: commentCtrl.text,
        buyerName: buyerName,
      );
      setState(() => _reviewed = true);
      widget.onReviewed?.call();
      if (mounted) showSnack(context, 'Terima kasih atas ulasanmu!');
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    } finally {
      commentCtrl.dispose();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _chat() {
    final partnerId = widget.asSeller ? o.buyerId : o.sellerId;
    final name = Uri.encodeComponent(widget.asSeller ? o.buyerName : o.sellerName);
    context.push('/chat/$partnerId?name=$name');
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.outline.withOpacity(0.5))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(o.code,
              style: const TextStyle(
                  fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.muted)),
          const Spacer(),
          StatusChip(o.status),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          ProductImage(url: o.productImage, width: 64, height: 64, radius: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(o.productTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(widget.asSeller ? 'Pembeli: ${o.buyerName}' : 'Penjual: ${o.sellerName}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
              Text('${o.qty} x ${rupiah(o.price)}  •  ${o.paymentMethod}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            ]),
          ),
        ]),
        const SizedBox(height: 10),
        _tracker(),
        const SizedBox(height: 8),
        Row(children: [
          Text(dateTimeLabel(o.createdAt),
              style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          const Spacer(),
          Text(rupiah(o.total),
              style: const TextStyle(
                  fontWeight: FontWeight.w800, color: AppColors.primary, fontSize: 15)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 40)),
                  onPressed: _chat,
                  child: const Text('Chat'))),
          ..._actions(),
        ]),
      ]),
    );
  }

  Widget _tracker() {
    if (o.status == 'dibatalkan') {
      return const Row(children: [
        Icon(Icons.cancel, color: AppColors.error, size: 18),
        SizedBox(width: 6),
        Text('Pesanan dibatalkan',
            style: TextStyle(color: AppColors.error, fontSize: 12)),
      ]);
    }
    final step = o.status == 'menunggu' ? 0 : (o.status == 'diproses' ? 1 : 2);
    Widget dot(int i, String label) => Expanded(
          child: Column(children: [
            Icon(i <= step ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18, color: i <= step ? AppColors.primary : AppColors.outline),
            const SizedBox(height: 2),
            Text(label,
                style: TextStyle(
                    fontSize: 10,
                    color: i <= step ? AppColors.text : AppColors.muted)),
          ]),
        );
    return Row(children: [dot(0, 'Dibuat'), dot(1, 'Diproses'), dot(2, 'Selesai')]);
  }

  List<Widget> _actions() {
    Widget btn(String label, VoidCallback? f, {bool danger = false, Color? color}) =>
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 8),
            child: FilledButton(
              style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  backgroundColor:
                      color ?? (danger ? AppColors.error : AppColors.primary)),
              onPressed: _busy ? null : f,
              child: Text(label, style: const TextStyle(fontSize: 13)),
            ),
          ),
        );
    if (widget.asSeller) {
      if (o.status == 'menunggu') {
        return [
          btn('Tolak', () => _setStatus('dibatalkan', confirm: 'Tolak pesanan ini?'), danger: true),
          btn('Proses', () => _setStatus('diproses')),
        ];
      }
      if (o.status == 'diproses') {
        return [btn('Selesaikan', () => _setStatus('selesai', confirm: 'Tandai pesanan selesai?'))];
      }
    } else {
      if (o.status == 'menunggu') {
        return [btn('Batalkan', () => _setStatus('dibatalkan', confirm: 'Batalkan pesanan ini?'), danger: true)];
      }
      if (o.status == 'selesai') {
        return _reviewed
            ? [btn('Sudah Diulas', null, color: AppColors.muted)]
            : [btn('Beri Rating', _openRatingDialog, color: AppColors.warning)];
      }
    }
    return [];
  }
}
