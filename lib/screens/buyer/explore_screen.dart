import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

/// Halaman jelajahi, cari, filter kategori & game, serta urutkan harga.
class ExploreScreen extends StatefulWidget {
  final String? initialCategory;
  final String? initialGame;
  final String? initialQuery;
  final bool showBack;

  const ExploreScreen({
    super.key,
    this.initialCategory,
    this.initialGame,
    this.initialQuery,
    this.showBack = false,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  late final TextEditingController _search;

  String? _category;
  String? _game;
  String _sort = 'newest';

  late Future<List<Product>> _future;
  late Future<List<String>> _gamesFuture;

  static const _sorts = <String, String>{
    'newest': 'Terbaru',
    'price_asc': 'Termurah',
    'price_desc': 'Termahal',
  };

  @override
  void initState() {
    super.initState();

    _search = TextEditingController(
      text: widget.initialQuery ?? '',
    );

    _category = widget.initialCategory;
    _game = widget.initialGame;

    _future = _load();

    // Mengambil daftar game langsung dari Supabase.
    _gamesFuture = SupabaseService.instance.fetchPopularGames();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<List<Product>> _load() => SupabaseService.instance.fetchProducts(
        category: _category,
        game: _game,
        query: _search.text,
        sort: _sort,
      );

  // Memuat ulang produk setelah filter berubah.
  void _reload() {
    setState(() {
      _future = _load();
    });
  }

  // Refresh produk sekaligus daftar game.
  Future<void> _refresh() async {
    setState(() {
      _future = _load();
      _gamesFuture = SupabaseService.instance.fetchPopularGames();
    });

    await _future.catchError((_) => <Product>[]);
    await _gamesFuture.catchError((_) => <String>[]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBack,
        title: const Text('Jelajahi Produk'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort),
            initialValue: _sort,
            onSelected: (v) {
              _sort = v;
              _reload();
            },
            itemBuilder: (_) => [
              for (final e in _sorts.entries)
                PopupMenuItem(
                  value: e.key,
                  child: Row(
                    children: [
                      Icon(
                        _sort == e.key ? Icons.check : Icons.circle_outlined,
                        size: 16,
                        color: _sort == e.key
                            ? AppColors.primary
                            : AppColors.muted,
                      ),
                      const SizedBox(width: 8),
                      Text(e.value),
                    ],
                  ),
                ),
            ],
          ),
          const CartButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          // PENCARIAN
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _reload(),
              decoration: InputDecoration(
                hintText: 'Cari nama produk atau game...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _search.clear();
                    _reload();
                  },
                ),
              ),
            ),
          ),

          // FILTER KATEGORI
          SizedBox(
            height: 40,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                _catChip(null, 'Semua Kategori'),
                for (final e in Product.categories.entries)
                  _catChip(e.key, e.value),
              ],
            ),
          ),

          const SizedBox(height: 6),

          // FILTER GAME DINAMIS DARI SUPABASE
          SizedBox(
            height: 36,
            child: FutureBuilder<List<String>>(
              future: _gamesFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done &&
                    !snap.hasData) {
                  return const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    ),
                  );
                }

                if (snap.hasError) {
                  return const Center(
                    child: Text(
                      'Gagal memuat daftar game',
                      style: TextStyle(
                        color: AppColors.muted,
                        fontSize: 11,
                      ),
                    ),
                  );
                }

                final games = snap.data ?? [];

                return ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  scrollDirection: Axis.horizontal,
                  children: [
                    _gameChip(null, 'Semua Game'),

                    // Game berasal dari produk yang tersimpan.
                    for (final g in games) _gameChip(g, g),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 10),

          // DAFTAR PRODUK
          Expanded(
            child: FutureBuilder<List<Product>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snap.hasError) {
                  return ErrorState(
                    error: snap.error!,
                    onRetry: _reload,
                  );
                }

                final list = snap.data ?? [];

                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    title: 'Produk tidak ditemukan',
                    subtitle: 'Coba kata kunci, kategori, atau game lain.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ProductGrid(
                    products: list,
                    onTap: (p) => context.push(
                      '/product/${p.id}',
                      extra: p,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // CHIP KATEGORI
  Widget _catChip(String? key, String label) {
    final selected = _category == key;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.primary,
        showCheckmark: false,
        labelStyle: TextStyle(
          color: selected ? Colors.white : AppColors.text,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        onSelected: (_) {
          _category = key;
          _reload();
        },
      ),
    );
  }

  // CHIP GAME
  Widget _gameChip(String? game, String label) {
    final selected = _game == game;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppColors.blush,
        checkmarkColor: AppColors.primary,
        side: BorderSide(
          color:
              selected ? AppColors.primary : AppColors.outline.withOpacity(0.7),
        ),
        labelStyle: TextStyle(
          color: selected ? AppColors.primary : AppColors.muted,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          fontSize: 11,
        ),
        onSelected: (_) {
          _game = selected ? null : game;
          _reload();
        },
      ),
    );
  }
}
