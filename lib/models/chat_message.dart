class ChatMessage {
  final String id;
  final String senderId;
  final String receiverId;
  final String content;
  final bool isRead;
  final DateTime createdAt;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.content,
    required this.isRead,
    required this.createdAt,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> m) => ChatMessage(
        id: m['id'].toString(),
        senderId: m['sender_id'] as String,
        receiverId: m['receiver_id'] as String,
        content: (m['content'] ?? '') as String,
        isRead: (m['is_read'] ?? false) as bool,
        createdAt: DateTime.parse(m['created_at'] as String),
      );
}

/// Ringkasan percakapan untuk daftar chat.
class Conversation {
  final String partnerId;
  final String partnerName;
  final String partnerRole;
  final bool partnerVerified;
  final String lastMessage;
  final DateTime lastTime;
  final int unread;

  const Conversation({
    required this.partnerId,
    required this.partnerName,
    required this.partnerRole,
    required this.partnerVerified,
    required this.lastMessage,
    required this.lastTime,
    required this.unread,
  });
}
