import 'package:cloud_firestore/cloud_firestore.dart';

/// A single message in `chats/{chatId}/messages/{messageId}`.
class ChatMessage {
  final String id;
  final String senderId;
  final String text;
  final String? imageData;
  final DateTime? createdAt; // null for a moment while the server timestamp resolves
  final List<String> readBy; // uids that have seen the message (read receipts)

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    this.imageData,
    this.createdAt,
    this.readBy = const [],
  });

  factory ChatMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ChatMessage(
      id: doc.id,
      senderId: d['senderId'] as String? ?? '',
      text: d['text'] as String? ?? '',
      imageData: d['imageData'] as String?,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      readBy: List<String>.from(d['readBy'] as List? ?? const []),
    );
  }
}

/// Summary of a conversation in `chats/{chatId}` (used for the chat list).
class ChatSummary {
  final String id;
  final List<String> participants;
  final Map<String, String> names;
  final String lastMessage;
  final DateTime? updatedAt;

  const ChatSummary({
    required this.id,
    required this.participants,
    required this.names,
    required this.lastMessage,
    this.updatedAt,
  });

  factory ChatSummary.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return ChatSummary(
      id: doc.id,
      participants: List<String>.from(d['participants'] as List? ?? const []),
      names: Map<String, String>.from(d['participantNames'] as Map? ?? const {}),
      lastMessage: d['lastMessage'] as String? ?? '',
      updatedAt: (d['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  String otherUid(String me) => participants.firstWhere((u) => u != me, orElse: () => me);
  String otherName(String me) => names[otherUid(me)] ?? 'Chef';
}
