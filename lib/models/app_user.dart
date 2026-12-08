import 'package:cloud_firestore/cloud_firestore.dart';

/// A user profile document stored in `users/{uid}`.
class AppUser {
  final String uid;
  final String displayName;
  final String email;
  final String? photoData;

  const AppUser({
    required this.uid,
    required this.displayName,
    required this.email,
    this.photoData,
  });

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    return AppUser(
      uid: doc.id,
      displayName: d['displayName'] as String? ?? 'User',
      email: d['email'] as String? ?? '',
      photoData: d['photoData'] as String?,
    );
  }
}
