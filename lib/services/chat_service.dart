import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/chat_message.dart';

/// Real-time one-to-one chat with read receipts.
/// Data model:
///   chats/{chatId}                    participants, participantNames, lastMessage, updatedAt
///   chats/{chatId}/messages/{msgId}   senderId, text, imageData, createdAt, readBy[]
class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Deterministic id so two users always share the same conversation.
  static String chatIdFor(String a, String b) => ([a, b]..sort()).join('_');

  /// Creates the chat document if needed (merge keeps existing data).
  Future<String> openChat({
    required String myUid,
    required String myName,
    required String otherUid,
    required String otherName,
  }) async {
    final id = chatIdFor(myUid, otherUid);
    await _db.collection('chats').doc(id).set({
      'participants': [myUid, otherUid],
      'participantNames': {myUid: myName, otherUid: otherName},
    }, SetOptions(merge: true));
    return id;
  }

  /// All conversations of the user. Sorted on the client to avoid needing a composite index.
  Stream<List<ChatSummary>> chatsStream(String uid) => _db
      .collection('chats')
      .where('participants', arrayContains: uid)
      .snapshots()
      .map((s) {
        final list = s.docs.map(ChatSummary.fromDoc).toList();
        list.sort((a, b) => (b.updatedAt ?? DateTime(0)).compareTo(a.updatedAt ?? DateTime(0)));
        return list;
      });

  /// Live messages, newest first (the list view is reversed).
  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(String chatId) => _db
      .collection('chats/$chatId/messages')
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots();

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    String text = '',
    String? imageData,
  }) async {
    final msgRef = _db.collection('chats/$chatId/messages').doc();
    final batch = _db.batch();
    batch.set(msgRef, {
      'senderId': senderId,
      'text': text,
      'imageData': imageData,
      'createdAt': FieldValue.serverTimestamp(),
      'readBy': [senderId], // the sender has obviously read it
    });
    batch.set(
      _db.collection('chats').doc(chatId),
      {'lastMessage': imageData != null ? '📷 Photo' : text, 'updatedAt': FieldValue.serverTimestamp()},
      SetOptions(merge: true),
    );
    await batch.commit();
  }

  /// Read receipts: add my uid to `readBy` of every unread message from the other person.
  Future<void> markRead(String chatId, String myUid, List<QueryDocumentSnapshot<Map<String, dynamic>>> docs) async {
    final unread = docs.where((d) => !(List<String>.from(d['readBy'] ?? const [])).contains(myUid));
    if (unread.isEmpty) return;
    final batch = _db.batch();
    for (final d in unread) {
      batch.update(d.reference, {'readBy': FieldValue.arrayUnion([myUid])});
    }
    await batch.commit();
  }
}
