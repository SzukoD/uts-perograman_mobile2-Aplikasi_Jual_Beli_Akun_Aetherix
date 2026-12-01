import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Kamu harus login kembali untuk mengakses Aetherix.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Keluar', style: TextStyle(color: AppColors.error))),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    try {
      await context.read<AuthProvider>().logout();
      if (context.mounted) context.go('/login');
    } catch (e) {
      if (context.mounted) showSnack(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<AuthProvider>().profile;
    if (profile == null) return const SizedBox();
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [AppColors.dark, AppColors.primary]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(children: [
            CircleAvatar(
                radius: 30,
                backgroundColor: Colors.white,
                child: Text(profile.initial,
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary))),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(profile.displayName,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
                Text(profile.email,
                    style: const TextStyle(color: Colors.white70, fontSize: 12)),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                      color: Colors.white24, borderRadius: BorderRadius.circular(6)),
                  child: Text(profile.roleLabel,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _tile(context, Icons.edit_outlined, 'Edit Profil',
            () => context.push('/profile/edit')),
        if (profile.isBuyer)
          _tile(context, Icons.favorite_border, 'Wishlist',
              () => context.push('/wishlist')),
        _tile(context, Icons.notifications_none, 'Notifikasi',
            () => context.push('/notifications')),
        _tile(context, Icons.info_outline, 'Tentang Aplikasi', () {
          showAboutDialog(
            context: context,
            applicationName: 'Aetherix',
            applicationVersion: '1.0.0',
            applicationIcon: const Icon(Icons.sports_esports, color: AppColors.primary),
            children: const [
              Text('Marketplace jual beli akun game dengan chat terintegrasi, rating, dan order tracking. '
                  'Dibuat dengan Flutter, GoRouter & Supabase.')
            ],
          );
        }),
        const SizedBox(height: 8),
        _tile(context, Icons.logout, 'Keluar', () => _logout(context), danger: true),
      ]),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String label, VoidCallback onTap,
          {bool danger = false}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.outline.withOpacity(0.5))),
        child: ListTile(
          leading: Icon(icon, color: danger ? AppColors.error : AppColors.primary),
          title: Text(label,
              style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: danger ? AppColors.error : AppColors.text)),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      );
}
