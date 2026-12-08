import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../services/image_service.dart';
import '../widgets/state_views.dart';

/// Profile: shows the user, lets them change the avatar (saved in Firestore) and sign out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _uploading = false;

  Future<void> _changeAvatar(String uid) async {
    setState(() => _uploading = true);
    try {
      // Avatar is compressed to Base64 and saved in users/{uid}.photoData.
      final data = await ImageService().pickAsBase64(maxWidth: 400);
      if (data != null) await FirestoreService().updateProfile(uid, photoData: data);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Upload failed. Check your connection.')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = context.read<AuthProvider>().user!.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: StreamBuilder<AppUser>(
        stream: FirestoreService().userStream(uid),
        builder: (context, snap) {
          if (!snap.hasData) return const LoadingView();
          final u = snap.data!;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                GestureDetector(
                  onTap: _uploading ? null : () => _changeAvatar(uid),
                  child: Stack(alignment: Alignment.center, children: [
                    CircleAvatar(
                      radius: 56,
                      backgroundImage: u.photoData != null ? MemoryImage(ImageService.decode(u.photoData!)) : null,
                      child: u.photoData == null ? Text(u.displayName[0].toUpperCase(), style: const TextStyle(fontSize: 40)) : null,
                    ),
                    if (_uploading) const CircularProgressIndicator(),
                  ]),
                ),
                const SizedBox(height: 8),
                const Text('Tap the picture to change it', style: TextStyle(color: Colors.grey)),
                const SizedBox(height: 16),
                Text(u.displayName, style: Theme.of(context).textTheme.headlineSmall),
                Text(u.email),
                const SizedBox(height: 32),
                OutlinedButton.icon(
                  icon: const Icon(Icons.logout),
                  label: const Text('Sign out'),
                  onPressed: () => context.read<AuthProvider>().signOut(),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}
