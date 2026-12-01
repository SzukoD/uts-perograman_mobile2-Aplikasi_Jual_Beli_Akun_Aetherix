import 'package:flutter/material.dart';

import '../../models/order_model.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';
import '../../widgets/order_card.dart';

/// Kelola pesanan penjual, dikelompokkan per status (realtime).
class SellerOrdersScreen extends StatefulWidget {
  const SellerOrdersScreen({super.key});

  @override
  State<SellerOrdersScreen> createState() => _SellerOrdersScreenState();
}

class _SellerOrdersScreenState extends State<SellerOrdersScreen> {
  late final Stream<List<OrderModel>> _stream = SupabaseService.instance.orderStream();

  static const _tabs = <String, String>{
    'menunggu': 'Baru',
    'diproses': 'Diproses',
    'selesai': 'Selesai',
    'dibatalkan': 'Batal',
  };

  @override
  Widget build(BuildContext context) {
    final me = SupabaseService.instance.currentUserId;
    return DefaultTabController(
      length: _tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Kelola Pesanan'),
          bottom: TabBar(tabs: [for (final t in _tabs.values) Tab(text: t)]),
        ),
        body: StreamBuilder<List<OrderModel>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) return ErrorState(error: snap.error!, onRetry: () {});
            if (!snap.hasData) return const Center(child: CircularProgressIndicator());
            final mine = snap.data!.where((o) => o.sellerId == me).toList();
            return TabBarView(children: [
              for (final key in _tabs.keys)
                Builder(builder: (_) {
                  final list = mine.where((o) => o.status == key).toList();
                  if (list.isEmpty) {
                    return const EmptyState(
                        icon: Icons.inbox_outlined, title: 'Tidak ada pesanan');
                  }
                  return ListView(
                    padding: const EdgeInsets.all(16),
                    children: [for (final o in list) OrderCard(order: o, asSeller: true)],
                  );
                }),
            ]);
          },
        ),
      ),
    );
  }
}
