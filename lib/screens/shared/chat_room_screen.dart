import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/chat_message.dart';
import '../../models/product.dart';
import '../../services/supabase_service.dart';
import '../../widgets/common.dart';

/// Ruang chat realtime antara pembeli dan penjual.
class ChatRoomScreen extends StatefulWidget {
  final String partnerId;
  final String partnerName;
  final Product? product;

  const ChatRoomScreen({
    super.key,
    required this.partnerId,
    required this.partnerName,
    this.product,
  });

  @override
  State<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<ChatRoomScreen> {
  final _svc = SupabaseService.instance;
  final _ctrl = TextEditingController();

  late final Stream<List<ChatMessage>> _stream;
  late final String _me;

  bool _sending = false;
  int _lastCount = 0;

  String? _partnerRole;
  bool _partnerVerified = false;

  @override
  void initState() {
    super.initState();

    _me = _svc.uid;
    _stream = _svc.messageStream(widget.partnerId);

    _loadPartnerProfile();

    _svc.markConversationRead(widget.partnerId).catchError((_) {});
  }

  Future<void> _loadPartnerProfile() async {
    try {
      final profile = await _svc.fetchPublicProfile(widget.partnerId);

      if (!mounted || profile == null) return;

      setState(() {
        _partnerRole = (profile['role'] ?? 'buyer').toString();

        _partnerVerified = profile['is_verified_seller'] == true;
      });
    } catch (e) {
      debugPrint('Gagal mengambil profil lawan chat: $e');
    }
  }

  @override
  void dispose() {
    _svc.markConversationRead(widget.partnerId).catchError((_) {});
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _ctrl.text).trim();

    if (text.isEmpty) return;

    if (text.length > 1000) {
      showSnack(
        context,
        'Pesan terlalu panjang (maks 1000 karakter)',
        error: true,
      );
      return;
    }

    setState(() => _sending = true);

    try {
      await _svc.sendMessage(widget.partnerId, text);

      if (preset == null) {
        _ctrl.clear();
      }
    } catch (e) {
      if (mounted) {
        showSnack(context, errMsg(e), error: true);
      }
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;

    return Scaffold(
      backgroundColor: AppColors.bg,

      // APP BAR
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.blush,
              child: Text(
                widget.partnerName.isNotEmpty
                    ? widget.partnerName[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.partnerName,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (_partnerRole != null)
                    Row(
                      children: [
                        Text(
                          _partnerRole == 'seller' ? 'SELLER' : 'BUYER',
                          style: const TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.muted,
                          ),
                        ),
                        if (_partnerVerified) ...[
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.verified,
                            size: 13,
                            color: AppColors.primary,
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),

      // BODY
      body: Column(
        children: [
          if (p != null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  ProductImage(
                    url: p.imageUrl,
                    width: 48,
                    height: 48,
                    radius: 8,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          rupiah(p.price),
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _sending
                        ? null
                        : () => _send(
                              'Halo kak, apakah "${p.title}" masih ready?',
                            ),
                    child: const Text('Tanya Ready?'),
                  ),
                ],
              ),
            ),

          // DAFTAR PESAN REALTIME
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _stream,
              builder: (context, snap) {
                if (snap.hasError) {
                  return ErrorState(
                    error: snap.error!,
                    onRetry: () => setState(() {}),
                  );
                }

                if (!snap.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final msgs = snap.data!;

                if (msgs.length > _lastCount) {
                  if (msgs.isNotEmpty && msgs.last.senderId != _me) {
                    _svc
                        .markConversationRead(widget.partnerId)
                        .catchError((_) {});
                  }

                  _lastCount = msgs.length;
                }

                if (msgs.isEmpty) {
                  return const EmptyState(
                    icon: Icons.waving_hand_outlined,
                    title: 'Mulai percakapan',
                    subtitle: 'Kirim pesan pertamamu.',
                  );
                }

                final rev = msgs.reversed.toList();

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  itemCount: rev.length,
                  itemBuilder: (_, i) {
                    final m = rev[i];

                    final older = i + 1 < rev.length ? rev[i + 1] : null;

                    final showDate = older == null ||
                        dateLabel(older.createdAt) != dateLabel(m.createdAt);

                    return Column(
                      children: [
                        if (showDate)
                          Container(
                            margin: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.outline.withOpacity(0.4),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              dateLabel(m.createdAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                        _Bubble(
                          message: m,
                          mine: m.senderId == _me,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // INPUT PESAN
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              color: Colors.white,
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ketik pesan...',
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _sending ? null : _send,
                      child: const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(
                          Icons.send,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// BUBBLE CHAT
class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;

  const _Bubble({
    required this.message,
    required this.mine,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
        decoration: BoxDecoration(
          color: mine ? AppColors.dark : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(mine ? 18 : 4),
            bottomRight: Radius.circular(mine ? 4 : 18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                message.content,
                style: TextStyle(
                  color: mine ? Colors.white : AppColors.text,
                  height: 1.35,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  timeHM(message.createdAt),
                  style: TextStyle(
                    fontSize: 10,
                    color: mine ? Colors.white60 : AppColors.muted,
                  ),
                ),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isRead ? Icons.done_all : Icons.done,
                    size: 14,
                    color: Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
