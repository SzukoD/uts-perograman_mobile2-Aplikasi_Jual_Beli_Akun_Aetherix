import 'base_entity.dart';

/// OOP - ABSTRACTION & ENCAPSULATION:
/// Kelas abstrak MarketplaceProduct mengenkapsulasi harga (_price) dan stok (_stock),
/// serta mendefinisikan method polimorfik untuk biaya layanan & info pengiriman.
abstract class Product extends BaseEntity {
  final String sellerId;
  final String title;
  final String category; // akun | item | topup
  final String game;
  final int _price; // Encapsulation: private field
  final String description;
  final String? imageUrl;
  final int _stock; // Encapsulation: private field
  final String sellerName;
  final bool sellerVerified;

  const Product({
    required super.id,
    required this.sellerId,
    required this.title,
    required this.category,
    required this.game,
    required int price,
    required this.description,
    required int stock,
    required super.createdAt,
    required this.sellerName,
    this.sellerVerified = false,
    this.imageUrl,
  })  : _price = price,
        _stock = stock;

  // Encapsulated Getters
  int get price => _price;
  int get stock => _stock;
  bool get inStock => _stock > 0;

  static const categories = <String, String>{
    'akun': 'Akun Game',
    'item': 'Item Game',
    'topup': 'Top Up',
  };

  static const popularGames = <String>[
    'Mobile Legends',
    'Valorant',
    'Genshin Impact',
    'Free Fire',
    'PUBG Mobile',
    'Roblox',
    'Honor of Kings',
  ];

  String get categoryLabel => categories[category] ?? category;

  // OOP - POLYMORPHISM: di-override oleh masing-masing subclass
  int calculateServiceFee();
  String get deliveryGuarantee;
  String get typeBadge;

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'seller_id': sellerId,
        'title': title,
        'category': category,
        'game': game,
        'price': _price,
        'description': description,
        'image_url': imageUrl,
        'stock': _stock,
      };

  /// Factory Constructor yang menerapkan Polymorphism (mengembalikan subclass sesuai kategori).
  factory Product.fromMap(Map<String, dynamic> m) {
    var seller = 'Penjual';
    var verified = false;
    final prof = m['profiles'];
    if (prof is Map) {
      final store = prof['store_name'];
      final full = prof['full_name'];
      verified = (prof['is_verified_seller'] ?? false) as bool;
      if (store is String && store.trim().isNotEmpty) {
        seller = store;
      } else if (full is String && full.trim().isNotEmpty) {
        seller = full;
      }
    }

    final cat = (m['category'] ?? 'akun') as String;
    final id = m['id'] as String;
    final sellerId = m['seller_id'] as String;
    final title = (m['title'] ?? '') as String;
    final game = (m['game'] ?? '') as String;
    final price = (m['price'] as num).toInt();
    final description = (m['description'] ?? '') as String;
    final imageUrl = m['image_url'] as String?;
    final stock = ((m['stock'] ?? 0) as num).toInt();
    final createdAt = DateTime.parse(m['created_at'] as String);

    switch (cat) {
      case 'topup':
        return TopUpProduct(
          id: id,
          sellerId: sellerId,
          title: title,
          game: game,
          price: price,
          description: description,
          stock: stock,
          createdAt: createdAt,
          sellerName: seller,
          sellerVerified: verified,
          imageUrl: imageUrl,
        );
      case 'item':
        return GameItemProduct(
          id: id,
          sellerId: sellerId,
          title: title,
          game: game,
          price: price,
          description: description,
          stock: stock,
          createdAt: createdAt,
          sellerName: seller,
          sellerVerified: verified,
          imageUrl: imageUrl,
        );
      default:
        return GameAccountProduct(
          id: id,
          sellerId: sellerId,
          title: title,
          game: game,
          price: price,
          description: description,
          stock: stock,
          createdAt: createdAt,
          sellerName: seller,
          sellerVerified: verified,
          imageUrl: imageUrl,
        );
    }
  }
}

/// OOP - INHERITANCE 1: Produk Jual Beli Akun Game
class GameAccountProduct extends Product {
  const GameAccountProduct({
    required super.id,
    required super.sellerId,
    required super.title,
    required super.game,
    required super.price,
    required super.description,
    required super.stock,
    required super.createdAt,
    required super.sellerName,
    super.sellerVerified,
    super.imageUrl,
  }) : super(category: 'akun');

  @override
  int calculateServiceFee() => (price * 0.03).round().clamp(2500, 50000);

  @override
  String get deliveryGuarantee => 'Proteksi Serah Terima Akun + Chat Penjual';

  @override
  String get typeBadge => 'Akun Game';
}

/// OOP - INHERITANCE 2: Produk Item / Skin Game
class GameItemProduct extends Product {
  const GameItemProduct({
    required super.id,
    required super.sellerId,
    required super.title,
    required super.game,
    required super.price,
    required super.description,
    required super.stock,
    required super.createdAt,
    required super.sellerName,
    super.sellerVerified,
    super.imageUrl,
  }) : super(category: 'item');

  @override
  int calculateServiceFee() => (price * 0.02).round().clamp(1500, 25000);

  @override
  String get deliveryGuarantee => 'Pengiriman Item In-Game Terverifikasi';

  @override
  String get typeBadge => 'Item Game';
}

/// OOP - INHERITANCE 3: Produk Top Up Mata Uang Game
class TopUpProduct extends Product {
  const TopUpProduct({
    required super.id,
    required super.sellerId,
    required super.title,
    required super.game,
    required super.price,
    required super.description,
    required super.stock,
    required super.createdAt,
    required super.sellerName,
    super.sellerVerified,
    super.imageUrl,
  }) : super(category: 'topup');

  @override
  int calculateServiceFee() => 1000;

  @override
  String get deliveryGuarantee => 'Proses Top Up Instan 1-10 Menit';

  @override
  String get typeBadge => 'Top Up';
}
