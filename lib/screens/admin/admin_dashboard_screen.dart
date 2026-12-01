import 'package:flutter/material.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../models/product.dart';
import '../../models/profile.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  late Future<(List<Profile>, List<Product>, List<OrderModel>)> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<(List<Profile>, List<Product>, List<OrderModel>)> _load() async {
    final svc = SupabaseService.instance;
    final res = await Future.wait([
      svc.fetchAllProfiles(),
      svc.fetchProducts(),
      svc.fetchAllOrders(),
    ]);
    return (
      res[0] as List<Profile>,
      res[1] as List<Product>,
      res[2] as List<OrderModel>,
    );
  }

  void _reload() => setState(() {
        _future = _load();
      });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AetherixLogo(),
        actions: const [NotifBell(), SizedBox(width: 4)],
      ),
      body: FutureBuilder<(List<Profile>, List<Product>, List<OrderModel>)>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorState(error: snap.error!, onRetry: _reload);
          }
          final (users, products, orders) = snap.data!;
          final sellers = users.where((u) => u.isSeller).length;
          final verified = users.where((u) => u.isVerifiedSeller).length;
          final doneOrders = orders.where((o) => o.status == 'selesai').toList();
          final gmv = doneOrders.fold<int>(0, (s, o) => s + o.total);

          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              const Text('Dashboard Administrator',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.dark, AppColors.primary]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('TOTAL TRANSAKSI SELESAI (GMV)',
                      style: TextStyle(
                          color: Colors.white70, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(rupiah(gmv),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800)),
                  Text('${doneOrders.length} dari ${orders.length} total pesanan',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                _stat('Total User', '${users.length}', Icons.people_outline,
                    AppColors.primary),
                const SizedBox(width: 10),
                _stat('Penjual', '$sellers ($verified ✓)',
                    Icons.storefront_outlined, AppColors.success),
                const SizedBox(width: 10),
                _stat('Listing', '${products.length}',
                    Icons.inventory_2_outlined, AppColors.warning),
              ]),
              const SizedBox(height: 18),
              const Text('Pesanan Terbaru di Platform',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              if (orders.isEmpty)
                const EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'Belum ada transaksi')
              else
                for (final o in orders.take(8))
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppColors.outline.withOpacity(0.5)),
                    ),
                    child: Row(children: [
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(o.productTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              Text('${o.buyerName} → ${o.sellerName}',
                                  style: const TextStyle(
                                      color: AppColors.muted, fontSize: 12)),
                              Text(rupiah(o.total),
                                  style: const TextStyle(
                                      color: AppColors.primary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13)),
                            ]),
                      ),
                      StatusChip(o.status),
                    ]),
                  ),
            ]),
          );
        },
      ),
    );
  }

  Widget _stat(String label, String value, IconData icon, Color color) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.outline.withOpacity(0.5))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 6),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ]),
        ),
      );
}
