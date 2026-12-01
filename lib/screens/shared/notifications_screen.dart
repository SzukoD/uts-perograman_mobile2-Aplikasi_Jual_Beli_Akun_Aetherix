import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../providers/notif_provider.dart';
import '../../widgets/common.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final np = context.watch<NotifProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifikasi'),
        actions: [
          if (np.unread > 0)
            TextButton(
                onPressed: () => np.markAllRead(),
                child: const Text('Tandai semua dibaca')),
        ],
      ),
      body: np.items.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none,
              title: 'Belum ada notifikasi',
              subtitle: 'Info pesanan dan chat akan muncul di sini.')
          : ListView.separated(
              itemCount: np.items.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (_, i) {
                final n = np.items[i];
                return ListTile(
                  tileColor: n.isRead ? Colors.white : AppColors.blush.withOpacity(0.4),
                  leading: CircleAvatar(
                    backgroundColor: AppColors.blush,
                    child: Icon(
                        n.type == 'chat'
                            ? Icons.chat_bubble_outline
                            : Icons.receipt_long_outlined,
                        color: AppColors.primary),
                  ),
                  title: Text(n.title,
                      style: TextStyle(
                          fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w800)),
                  subtitle: Text('${n.body}\n${relativeTime(n.createdAt)}'),
                  isThreeLine: true,
                  onTap: () => np.markRead(n),
                );
              },
            ),
    );
  }
}
