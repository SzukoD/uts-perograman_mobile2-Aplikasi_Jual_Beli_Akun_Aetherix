import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Product>> _future;
  late Future<List<String>> _gamesFuture;
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _future = SupabaseService.instance.fetchProducts(limit: 8);
    _gamesFuture = SupabaseService.instance.fetchPopularGames();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    setState(() {
      _future = SupabaseService.instance.fetchProducts(limit: 8);
      _gamesFuture = SupabaseService.instance.fetchPopularGames();
    });

    await _future.catchError((_) => <Product>[]);
    await _gamesFuture.catchError((_) => <String>[]);
  }

  void _openList({String? category, String? game, String? query}) {
    final params = <String, String>{};

    if (category != null && category.isNotEmpty) {
      params['category'] = category;
    }

    if (game != null && game.isNotEmpty) {
      params['game'] = game;
    }

    if (query != null && query.trim().isNotEmpty) {
      params['q'] = query.trim();
    }

    final uri = Uri(
      path: '/explore',
      queryParameters: params.isEmpty ? null : params,
    );

    context.push(uri.toString());
  }

  void _openProduct(Product p) {
    context.push('/product/${p.id}', extra: p);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const AetherixLogo(),
        actions: const [
          NotifBell(),
          CartButton(),
          SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (q) {
                  _openList(query: q);
                  _search.clear();
                },
                decoration: const InputDecoration(
                  hintText: 'Cari skin, akun, atau Top Up...',
                  prefixIcon: Icon(Icons.search),
                ),
              ),
            ),
            _banner(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _cat(Icons.person_pin_outlined, 'Akun Game', 'akun'),
                  const SizedBox(width: 12),
                  _cat(Icons.diamond_outlined, 'Item Game', 'item'),
                  const SizedBox(width: 12),
                  _cat(Icons.bolt, 'Top Up', 'topup'),
                ],
              ),
            ),
            const SectionTitle('Game Populer'),
            FutureBuilder<List<String>>(
              future: _gamesFuture,
              builder: (context, snap) {
                final games = snap.data ?? [];

                if (snap.connectionState != ConnectionState.done &&
                    games.isEmpty) {
                  return const SizedBox(
                    height: 40,
                    child: Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      ),
                    ),
                  );
                }

                if (games.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Text(
                      'Belum ada game dari produk yang dipublikasikan.',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 12,
                      ),
                    ),
                  );
                }

                return SizedBox(
                  height: 40,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: games.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final game = games[i];

                      return ActionChip(
                        backgroundColor: Colors.white,
                        side: BorderSide(
                          color: AppColors.outline.withOpacity(0.7),
                        ),
                        label: Text(
                          game,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        onPressed: () => _openList(game: game),
                      );
                    },
                  ),
                );
              },
            ),
            SectionTitle(
              'Listing Terbaru',
              trailing: TextButton(
                onPressed: () => _openList(),
                child: const Text('Lihat Semua'),
              ),
            ),
            FutureBuilder<List<Product>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }
                if (snap.hasError) {
                  return ErrorState(
                    error: snap.error!,
                    onRetry: _refresh,
                  );
                }
                final list = snap.data ?? [];

                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: EmptyState(
                      icon: Icons.storefront_outlined,
                      title: 'Belum ada produk',
                      subtitle: 'Penjual belum menambahkan produk.',
                    ),
                  );
                }

                return ProductGrid(
                  products: list,
                  shrink: true,
                  onTap: _openProduct,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _banner() => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              AppColors.dark,
              AppColors.primary,
              AppColors.secondary,
            ],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: Colors.white24,
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'PROMO SPECIAL',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Jual Beli Akun Game\nAman & Terpercaya',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Chat langsung dengan penjual, lacak pesananmu.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ],
        ),
      );

  Widget _cat(IconData icon, String label, String key) => Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openList(category: key),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.outline.withOpacity(0.5),
              ),
            ),
            child: Column(
              children: [
                Icon(icon, color: AppColors.primary),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
