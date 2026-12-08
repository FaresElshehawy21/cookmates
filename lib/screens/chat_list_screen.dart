import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_user.dart';
import '../models/chat_message.dart';
import '../providers/auth_provider.dart';
import '../services/chat_service.dart';
import '../services/firestore_service.dart';
import '../services/image_service.dart';
import '../widgets/state_views.dart';
import 'chat_screen.dart';

/// Lists the user's conversations in real time. The FAB lets them start a new one.
class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final me = context.read<AuthProvider>().user!;
    return Scaffold(
      appBar: AppBar(title: const Text('Chats')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add_comment),
        label: const Text('New chat'),
        onPressed: () => _pickUser(context, me.uid, me.displayName ?? 'Chef'),
      ),
      body: StreamBuilder<List<ChatSummary>>(
        stream: ChatService().chatsStream(me.uid),
        builder: (context, snap) {
          if (snap.hasError) return const EmptyView(icon: Icons.error_outline, message: 'Could not load chats.');
          if (!snap.hasData) return const LoadingView();
          final chats = snap.data!;
          if (chats.isEmpty) return const EmptyView(icon: Icons.chat_bubble_outline, message: 'No conversations yet.\nTap "New chat" to cook together!');
          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final c = chats[i];
              final name = c.otherName(me.uid);
              return ListTile(
                leading: CircleAvatar(child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?')),
                title: Text(name),
                subtitle: Text(c.lastMessage.isEmpty ? 'Say hi 👋' : c.lastMessage, maxLines: 1, overflow: TextOverflow.ellipsis),
                onTap: () => Navigator.push(context, MaterialPageRoute(
                  builder: (_) => ChatScreen(chatId: c.id, otherUid: c.otherUid(me.uid), otherName: name))),
              );
            },
          );
        },
      ),
    );
  }

  /// Bottom sheet with every other registered user.
  void _pickUser(BuildContext context, String myUid, String myName) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => StreamBuilder<List<AppUser>>(
        stream: FirestoreService().allUsersStream(),
        builder: (_, snap) {
          if (!snap.hasData) return const SizedBox(height: 200, child: LoadingView());
          final users = snap.data!.where((u) => u.uid != myUid).toList();
          if (users.isEmpty) return const SizedBox(height: 200, child: EmptyView(icon: Icons.group_off, message: 'No other users yet.\nInvite a friend!'));
          return ListView(shrinkWrap: true, children: [
            for (final u in users)
              ListTile(
                leading: CircleAvatar(
                  backgroundImage: u.photoData != null ? MemoryImage(ImageService.decode(u.photoData!)) : null,
                  child: u.photoData == null ? Text(u.displayName[0].toUpperCase()) : null,
                ),
                title: Text(u.displayName),
                subtitle: Text(u.email),
                onTap: () async {
                  final nav = Navigator.of(context);
                  Navigator.pop(sheetContext);
                  final chatId = await ChatService().openChat(
                      myUid: myUid, myName: myName, otherUid: u.uid, otherName: u.displayName);
                  nav.push(MaterialPageRoute(builder: (_) => ChatScreen(chatId: chatId, otherUid: u.uid, otherName: u.displayName)));
                },
              ),
          ]);
        },
      ),
    );
  }
}
