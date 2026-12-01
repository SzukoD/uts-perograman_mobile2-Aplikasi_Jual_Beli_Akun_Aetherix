import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/theme.dart';
import '../../models/profile.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

/// Admin: Kelola Pengguna, Verifikasi Seller, dan Suspend Akun.
class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  late Future<List<Profile>> _future;

  @override
  void initState() {
    super.initState();
    _future = SupabaseService.instance.fetchAllProfiles();
  }

  void _reload() => setState(() {
        _future = SupabaseService.instance.fetchAllProfiles();
      });

  Future<void> _toggleVerify(Profile u) async {
    try {
      await SupabaseService.instance
          .adminSetVerifiedSeller(u.id, !u.isVerifiedSeller);
      if (mounted) {
        showSnack(
            context,
            !u.isVerifiedSeller
                ? '${u.displayName} diverifikasi'
                : 'Verifikasi ${u.displayName} dicabut');
      }
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    }
  }

  Future<void> _toggleBan(Profile u) async {
    try {
      await SupabaseService.instance.adminSetBanned(u.id, !u.isBanned);
      if (mounted) {
        showSnack(
            context,
            !u.isBanned
                ? '${u.displayName} dinonaktifkan'
                : '${u.displayName} diaktifkan kembali');
      }
      _reload();
    } catch (e) {
      if (mounted) showSnack(context, errMsg(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = SupabaseService.instance.currentUserId;
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Pengguna')),
      body: FutureBuilder<List<Profile>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return ErrorState(error: snap.error!, onRetry: _reload);
          }
          final users = snap.data ?? [];
          if (users.isEmpty) {
            return const EmptyState(
                icon: Icons.people_outline, title: 'Belum ada pengguna');
          }
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: users.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final u = users[i];
                final isSelf = u.id == me;
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: u.isBanned
                            ? AppColors.error
                            : AppColors.outline.withOpacity(0.5)),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          CircleAvatar(
                            backgroundColor: AppColors.blush,
                            child: Text(u.initial,
                                style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(children: [
                                    Flexible(
                                      child: Text(u.displayName,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                    ),
                                    if (u.isVerifiedSeller) ...[
                                      const SizedBox(width: 4),
                                      const Icon(Icons.verified,
                                          size: 16, color: AppColors.primary),
                                    ],
                                  ]),
                                  Text(u.email,
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.muted)),
                                  Text(
                                      '${u.roleLabel}${u.isBanned ? ' • NONAKTIF' : ''}',
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: u.isBanned
                                              ? AppColors.error
                                              : AppColors.primary)),
                                ]),
                          ),
                        ]),
                        if (!isSelf && !u.isAdmin) ...[
                          const SizedBox(height: 10),
                          Row(children: [
                            if (u.isSeller)
                              Expanded(
                                child: OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 38)),
                                  onPressed: () => _toggleVerify(u),
                                  child: Text(u.isVerifiedSeller
                                      ? 'Cabut Verifikasi'
                                      : 'Verifikasi Seller'),
                                ),
                              ),
                            if (u.isSeller) const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  backgroundColor: u.isBanned
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                                onPressed: () => _toggleBan(u),
                                child: Text(u.isBanned ? 'Aktifkan' : 'Suspend'),
                              ),
                            ),
                          ]),
                        ],
                      ]),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
