import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';

/// Riwayat & tracking pesanan pembeli (realtime) + status ulasan.
class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends State<OrdersScreen> {
  late final Stream<List<OrderModel>> _stream =
      SupabaseService.instance.orderStream();
  Set<String> _reviewedIds = {};

  @override
  void initState() {
    super.initState();
    _loadReviewed();
  }

  Future<void> _loadReviewed() async {
    try {
      final ids = await SupabaseService.instance.fetchReviewedOrderIds();

      if (mounted) {
        setState(() => _reviewedIds = ids);
      }
    } catch (e, stackTrace) {
      debugPrint('=== LOAD REVIEWED ORDERS ERROR ===');
      debugPrint('$e');
      debugPrint('$stackTrace');
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = SupabaseService.instance.currentUserId;
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Saya')),
      body: StreamBuilder<List<OrderModel>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return ErrorState(
                error: snap.error!, onRetry: () => setState(() {}));
          }
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          final orders = snap.data!.where((o) => o.buyerId == me).toList();
          if (orders.isEmpty) {
            return const EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Belum ada pesanan',
                subtitle: 'Pesanan yang kamu buat akan muncul di sini.');
          }
          final spent = orders
              .where((o) => o.status != 'dibatalkan')
              .fold<int>(0, (s, o) => s + o.total);
          return ListView(padding: const EdgeInsets.all(16), children: [
            Container(
              padding: const EdgeInsets.all(14),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14)),
              child: Row(children: [
                const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(
                        '${orders.length} pesanan  •  Total belanja ${rupiah(spent)}',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700))),
              ]),
            ),
            for (final o in orders)
              OrderCard(
                order: o,
                asSeller: false,
                hasReviewed: _reviewedIds.contains(o.id),
                onReviewed: _loadReviewed,
              ),
          ]);
        },
      ),
    );
  }
}
