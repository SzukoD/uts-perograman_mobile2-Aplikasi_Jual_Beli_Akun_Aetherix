/// OOP - ABSTRACTION:
/// Kelas induk abstrak untuk semua entitas di aplikasi Aetherix.
abstract class BaseEntity {
  final String id;
  final DateTime createdAt;

  const BaseEntity({
    required this.id,
    required this.createdAt,
  });

  Map<String, dynamic> toMap();
}
