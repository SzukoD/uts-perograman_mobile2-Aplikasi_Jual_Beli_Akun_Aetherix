import 'base_entity.dart';

class Profile extends BaseEntity {
  final String fullName;
  final String email;
  final String? phone;
  final String role; // 'buyer' | 'seller' | 'admin'
  final String? storeName;
  final String? avatarUrl;
  final bool isVerifiedSeller;
  final bool isBanned;

  const Profile({
    required super.id,
    required this.fullName,
    required this.email,
    required this.role,
    required super.createdAt,
    this.phone,
    this.storeName,
    this.avatarUrl,
    this.isVerifiedSeller = false,
    this.isBanned = false,
  });

  bool get isSeller => role == 'seller';
  bool get isAdmin => role == 'admin';
  bool get isBuyer => role == 'buyer';

  String get roleLabel {
    if (isAdmin) return 'ADMINISTRATOR';
    if (isSeller) return isVerifiedSeller ? 'PENJUAL TERVERIFIKASI' : 'PENJUAL';
    return 'PEMBELI';
  }

  String get displayName {
    final store = storeName?.trim() ?? '';
    return isSeller && store.isNotEmpty ? store : (fullName.trim().isEmpty ? email : fullName);
  }

  String get initial {
    final src = displayName.trim();
    return src.isEmpty ? '?' : src[0].toUpperCase();
  }

  @override
  Map<String, dynamic> toMap() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'role': role,
        'store_name': storeName,
        'avatar_url': avatarUrl,
        'is_verified_seller': isVerifiedSeller,
        'is_banned': isBanned,
      };

  factory Profile.fromMap(Map<String, dynamic> m) => Profile(
        id: m['id'] as String,
        fullName: (m['full_name'] ?? '') as String,
        email: (m['email'] ?? '') as String,
        phone: m['phone'] as String?,
        role: (m['role'] ?? 'buyer') as String,
        storeName: m['store_name'] as String?,
        avatarUrl: m['avatar_url'] as String?,
        isVerifiedSeller: (m['is_verified_seller'] ?? false) as bool,
        isBanned: (m['is_banned'] ?? false) as bool,
        createdAt: m['created_at'] != null
            ? DateTime.parse(m['created_at'] as String)
            : DateTime.now(),
      );
}
