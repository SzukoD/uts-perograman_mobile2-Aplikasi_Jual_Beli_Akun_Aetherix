/// Kumpulan validasi form (dipakai di TextFormField.validator).
class Validators {
  static const _blockedDomains = {
    'example.com',
    'test.com',
    'mailinator.com',
    'tempmail.com',
    'yopmail.com',
    'guerrillamail.com',
    '10minutemail.com',
    'fake.com',
  };

  static String? required(String? v, [String field = 'Kolom ini']) {
    if (v == null || v.trim().isEmpty) return '$field wajib diisi';
    return null;
  }

  static String? name(String? v) {
    final r = required(v, 'Nama');
    if (r != null) return r;
    if (v!.trim().length < 3) return 'Nama minimal 3 karakter';
    return null;
  }

  /// Validasi email real: format RFC + blokir domain sementara/palsu.
  static String? email(String? v) {
    final r = required(v, 'Email');
    if (r != null) return r;
    final trimmed = v!.trim().toLowerCase();
    final ok = RegExp(r'^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$').hasMatch(trimmed);
    if (!ok) return 'Format email tidak valid (contoh: nama@gmail.com)';
    final domain = trimmed.split('@').last;
    if (_blockedDomains.contains(domain)) {
      return 'Gunakan email asli yang aktif (bukan email sementara)';
    }
    return null;
  }

  /// Nomor WhatsApp Indonesia: 08xx / 628xx / 8xx (9-13 digit).
  static String? phone(String? v) {
    final r = required(v, 'Nomor WhatsApp');
    if (r != null) return r;
    final d = v!.replaceAll(RegExp(r'[\s-]'), '');
    if (!RegExp(r'^(\+?62|0)?8\d{8,11}$').hasMatch(d)) {
      return 'Nomor tidak valid (contoh: 081234567890)';
    }
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Kata sandi wajib diisi';
    if (v.length < 8) return 'Kata sandi minimal 8 karakter';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Harus mengandung huruf dan angka';
    }
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) =>
      (v) {
        if (v == null || v.isEmpty) return 'Konfirmasi kata sandi wajib diisi';
        if (v != original()) return 'Kata sandi tidak sama';
        return null;
      };

  static String? price(String? v) {
    final r = required(v, 'Harga');
    if (r != null) return r;
    final n = int.tryParse(v!.replaceAll('.', '').trim());
    if (n == null) return 'Harga harus berupa angka';
    if (n < 1000) return 'Harga minimal Rp 1.000';
    if (n > 1000000000) return 'Harga terlalu besar';
    return null;
  }

  static String? stock(String? v) {
    final r = required(v, 'Stok');
    if (r != null) return r;
    final n = int.tryParse(v!.trim());
    if (n == null) return 'Stok harus berupa angka';
    if (n < 1) return 'Stok minimal 1';
    if (n > 9999) return 'Stok maksimal 9999';
    return null;
  }

  static String? title(String? v) {
    final r = required(v, 'Nama produk');
    if (r != null) return r;
    if (v!.trim().length < 5) return 'Nama produk minimal 5 karakter';
    if (v.trim().length > 80) return 'Nama produk maksimal 80 karakter';
    return null;
  }

  static String? description(String? v) {
    final r = required(v, 'Deskripsi');
    if (r != null) return r;
    if (v!.trim().length < 10) return 'Deskripsi minimal 10 karakter';
    return null;
  }
}
