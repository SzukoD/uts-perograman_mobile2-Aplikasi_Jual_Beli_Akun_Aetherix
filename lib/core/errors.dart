import 'package:supabase_flutter/supabase_flutter.dart';

/// Ubah exception menjadi pesan yang mudah dibaca pengguna.
String errMsg(Object e) {
  if (e is AuthException) {
    final m = e.message.toLowerCase();
    if (m.contains('invalid login')) return 'Email atau kata sandi salah';
    if (m.contains('already registered') || m.contains('already exists')) {
      return 'Email sudah terdaftar';
    }
    if (m.contains('not confirmed')) {
      return 'Email belum dikonfirmasi. Cek kotak masuk emailmu.';
    }
    if (m.contains('rate limit') || m.contains('too many')) {
      return 'Terlalu banyak percobaan, coba lagi beberapa saat lagi';
    }
    return e.message;
  }
  if (e is PostgrestException) {
    if (e.code == '42501') return 'Kamu tidak punya izin untuk aksi ini';
    return e.message;
  }
  final s = e.toString();
  if (s.contains('SocketException') || s.contains('ClientException')) {
    return 'Tidak ada koneksi internet';
  }
  return s.replaceFirst('Exception: ', '');
}
