import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/chat_message.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late Future<List<Conversation>> _future;
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _future = SupabaseService.instance.fetchConversations();
    _sub = SupabaseService.instance
        .allMessagesStream()
        .listen((_) => _reload(), onError: (_) {});
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = SupabaseService.instance.fetchConversations();
    });
  }

  Widget _roleBadge(String role) {
    final isSeller = role == 'seller';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: isSeller ? AppColors.blush : AppColors.outline.withOpacity(0.35),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isSeller ? 'SELLER' : 'BUYER',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: isSeller ? AppColors.primary : AppColors.muted,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat'), actions: const [NotifBell()]),
      body: FutureBuilder<List<Conversation>>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done && !snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError)
            return ErrorState(error: snap.error!, onRetry: _reload);
          final list = snap.data ?? [];
          if (list.isEmpty) {
            return const EmptyState(
                icon: Icons.chat_bubble_outline,
                title: 'Belum ada percakapan',
                subtitle:
                    'Buka detail produk lalu tekan "Chat" untuk menghubungi penjual.');
          }
          return ListView.separated(
            itemCount: list.length,
            separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
            itemBuilder: (_, i) {
              final c = list[i];
              return ListTile(
                tileColor: Colors.white,
                leading: CircleAvatar(
                    backgroundColor: AppColors.blush,
                    child: Text(c.partnerName[0].toUpperCase(),
                        style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800))),
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        c.partnerName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 7),
                    _roleBadge(c.partnerRole),
                    if (c.partnerVerified) ...[
                      const SizedBox(width: 4),
                      const Icon(Icons.verified,
                          size: 15, color: AppColors.primary),
                    ],
                  ],
                ),
                subtitle: Text(c.lastMessage,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(timeHM(c.lastTime),
                          style: const TextStyle(
                              fontSize: 11, color: AppColors.muted)),
                      if (c.unread > 0)
                        Container(
                          margin: const EdgeInsets.only(top: 4),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10)),
                          child: Text('${c.unread}',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        ),
                    ]),
                onTap: () async {
                  final name = Uri.encodeComponent(c.partnerName);
                  await context.push('/chat/${c.partnerId}?name=$name');
                  _reload();
                },
              );
            },
          );
        },
      ),
    );
  }
}
