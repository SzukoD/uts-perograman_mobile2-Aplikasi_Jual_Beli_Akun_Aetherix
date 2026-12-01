import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';

class SellerDashboardScreen extends StatefulWidget {
  const SellerDashboardScreen({super.key});

  @override
  State<SellerDashboardScreen> createState() => _SellerDashboardScreenState();
}

class _SellerDashboardScreenState extends State<SellerDashboardScreen> {
  late Future<int> _productCount;
  late final Stream<List<OrderModel>> _stream = SupabaseService.instance.orderStream();

  @override
  void initState() {
    super.initState();
    _productCount = _loadCount();
  }

  Future<int> _loadCount() async {
    final me = SupabaseService.instance.currentUserId;
    final list = await SupabaseService.instance.fetchProducts(sellerId: me);
    return list.length;
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    final me = SupabaseService.instance.currentUserId;
    return Scaffold(
      appBar: AppBar(
        title: const AetherixLogo(),
        actions: const [NotifBell(), SizedBox(width: 4)],
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) return ErrorState(error: snap.error!, onRetry: () => setState(() {}));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final orders = snap.data!.where((o) => o.sellerId == me).toList();
          final done = orders.where((o) => o.status == 'selesai');
          final revenue = done.fold<int>(0, (s, o) => s + o.total);
          final fresh = orders.where((o) => o.status == 'menunggu').length;
          final active = orders.where((o) => o.status == 'diproses').length;
          final recent = orders.take(5).toList();

          return RefreshIndicator(
            onRefresh: () async => setState(() {
              _productCount = _loadCount();
            }),
            child: ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                Flexible(
                  child: Text('Halo, ${profile?.displayName ?? 'Penjual'}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                ),
                if (profile?.isVerifiedSeller == true) ...[
                  const SizedBox(width: 6),
                  const Icon(Icons.verified, color: AppColors.primary, size: 20),
                ],
              ]),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [AppColors.dark, AppColors.primary]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('TOTAL PENDAPATAN',
                      style: TextStyle(color: Colors.white70, fontSize: 11, letterSpacing: 1)),
                  const SizedBox(height: 4),
                  Text(rupiah(revenue),
                      style: const TextStyle(
                          color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
                  Text('dari ${done.length} pesanan selesai',
                      style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
              const SizedBox(height: 12),
              Row(children: [
                _stat('Pesanan Baru', '$fresh', Icons.fiber_new, AppColors.warning),
                const SizedBox(width: 10),
                _stat('Diproses', '$active', Icons.autorenew, const Color(0xFF1830C2)),
                const SizedBox(width: 10),
                FutureBuilder<int>(
                  future: _productCount,
                  builder: (_, s) =>
                      _stat('Produk', '${s.data ?? '-'}', Icons.inventory_2, AppColors.primary),
                ),
              ]),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () async {
                  final changed = await context.push<bool>('/seller/product/new');
                  if (changed == true) {
                    setState(() {
                      _productCount = _loadCount();
                    });
                  }
                },
                icon: const Icon(Icons.add),
                label: const Text('Tambah Produk'),
              ),
              const SizedBox(height: 8),
              const Padding(
                padding: EdgeInsets.only(top: 12, bottom: 10),
                child: Text('Pesanan Terbaru',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              ),
              if (recent.isEmpty)
                const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'Belum ada pesanan',
                        subtitle: 'Pesanan dari pembeli akan tampil di sini.')),
              for (final o in recent) OrderCard(order: o, asSeller: true),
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
            Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text(label, style: const TextStyle(color: AppColors.muted, fontSize: 11)),
          ]),
        ),
      );
}
