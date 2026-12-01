# Aetherix - Marketplace Jual Beli Akun Game (Flutter + Supabase)

Fitur: registrasi/login (role Pembeli & Penjual), beranda + pencarian + filter, detail produk,
wishlist, keranjang, checkout + metode pembayaran (simulasi), tracking pesanan realtime,
chat realtime pembeli-penjual, notifikasi (in-app, realtime), dashboard penjual,
CRUD produk (dengan upload gambar), edit profil, validasi form.

## 1. Siapkan Supabase
1. Buat project di https://supabase.com
2. SQL Editor -> New query -> paste isi `supabase/schema.sql` -> Run.
3. Authentication -> Providers -> Email -> **matikan "Confirm email"** (agar bisa langsung login saat testing).
4. Project Settings -> API: salin **Project URL** dan **anon public key**.

## 2. Siapkan project Flutter
```bash
flutter create aetherix        # buat folder platform (android/ios)
cd aetherix
```
Lalu **timpa** dengan file dari zip ini: folder `lib/`, `pubspec.yaml`, `analysis_options.yaml`, `supabase/`.
Hapus `test/widget_test.dart` bawaan.

Buka `lib/core/config.dart`, isi `supabaseUrl` dan `supabaseAnonKey`.

```bash
flutter pub get
flutter run
```
Android: pastikan `minSdkVersion` minimal 21 (default Flutter sudah cukup).

## 3. Cara uji
1. Daftar akun **Penjual** -> tab Produk -> Tambah produk (beberapa).
2. Logout, daftar akun **Pembeli** -> beranda -> buka produk -> Chat / Keranjang / Beli Sekarang.
3. Kembali ke akun penjual: notifikasi muncul, proses pesanan, balas chat.

Catatan: pembayaran bersifat simulasi (tidak memakai payment gateway).
