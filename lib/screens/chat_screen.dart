import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/chat_message.dart';
import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
import '../services/image_service.dart';
import '../widgets/state_views.dart';
import 'call_screen.dart';

/// BONUS: real-time messaging with media sharing, read receipts, and a
/// video-call button. Messages arrive instantly through a Firestore snapshot stream.
class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUid;
  final String otherName;
  const ChatScreen({super.key, required this.chatId, required this.otherUid, required this.otherName});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chat = ChatService();
  final _controller = TextEditingController();
  bool _uploading = false;

  String get _me => context.read<AuthProvider>().user!.uid;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _sendText() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    await _chat.sendMessage(chatId: widget.chatId, senderId: _me, text: text);
  }

  Future<void> _sendImage() async {
    setState(() => _uploading = true);
    try {
      // Compress the photo to Base64 and store it inside the message document.
      final data = await ImageService().pickAsBase64();
      if (data != null) {
        await _chat.sendMessage(chatId: widget.chatId, senderId: _me, imageData: data);
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not send the photo. Check your connection.')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = _me;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.otherName),
        actions: [
          IconButton(
            tooltip: 'Cook together (video call)',
            icon: const Icon(Icons.videocam),
            // The channel name is the chat id, so both people join the same room.
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => CallScreen(channel: widget.chatId))),
          ),
        ],
      ),
      body: Column(children: [
        Expanded(
          child: StreamBuilder(
            stream: _chat.messagesStream(widget.chatId),
            builder: (context, snap) {
              if (snap.hasError) return const EmptyView(icon: Icons.error_outline, message: 'Could not load messages.');
              if (!snap.hasData) return const LoadingView();
              final docs = snap.data!.docs;
              // Mark incoming messages as read after the frame is built.
              WidgetsBinding.instance.addPostFrameCallback((_) => _chat.markRead(widget.chatId, me, docs));
              if (docs.isEmpty) return const EmptyView(icon: Icons.waving_hand, message: 'Say hello!');
              return ListView.builder(
                reverse: true, // newest at the bottom, list anchored to the bottom
                padding: const EdgeInsets.all(12),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final m = ChatMessage.fromDoc(docs[i]);
                  return _Bubble(message: m, mine: m.senderId == me, seen: m.readBy.contains(widget.otherUid));
                },
              );
            },
          ),
        ),
        if (_uploading) const LinearProgressIndicator(),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
            child: Row(children: [
              IconButton(icon: const Icon(Icons.image), onPressed: _uploading ? null : _sendImage),
              Expanded(
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(hintText: 'Message', border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)), contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8)),
                ),
              ),
              IconButton.filled(icon: const Icon(Icons.send), onPressed: _sendText),
            ]),
          ),
        ),
      ]),
    );
  }
}

/// One chat bubble with time and read receipt (one tick = sent, two blue ticks = seen).
class _Bubble extends StatelessWidget {
  final ChatMessage message;
  final bool mine;
  final bool seen;
  const _Bubble({required this.message, required this.mine, required this.seen});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.all(10),
        // 75% of the screen max, so long messages wrap instead of overflowing.
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: mine ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisSize: MainAxisSize.min, children: [
          if (message.imageData != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(ImageService.decode(message.imageData!), gaplessPlayback: true),
            ),
          if (message.text.isNotEmpty) Align(alignment: Alignment.centerLeft, child: Text(message.text)),
          const SizedBox(height: 2),
          Row(mainAxisSize: MainAxisSize.min, children: [
            Text(message.createdAt == null ? '' : DateFormat.Hm().format(message.createdAt!), style: const TextStyle(fontSize: 11, color: Colors.grey)),
            if (mine) ...[
              const SizedBox(width: 4),
              Icon(seen ? Icons.done_all : Icons.done, size: 14, color: seen ? Colors.blue : Colors.grey),
            ],
          ]),
        ]),
      ),
    );
  }
}
