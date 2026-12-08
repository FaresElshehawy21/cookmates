import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';
import '../models/meal.dart';

/// Cloud Firestore access for users and favourite recipes.
/// Offline persistence is enabled in main.dart, so reads/writes keep working
/// without internet and sync automatically when the connection returns.
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ---------- Favourites: users/{uid}/favorites/{mealId} ----------
  CollectionReference<Map<String, dynamic>> _favs(String uid) =>
      _db.collection('users').doc(uid).collection('favorites');

  /// Real-time stream: the UI updates instantly when a favourite changes.
  Stream<List<Meal>> favoritesStream(String uid) => _favs(uid)
      .orderBy('savedAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Meal.fromFavoriteMap(d.data())).toList());

  Future<void> addFavorite(String uid, Meal meal) =>
      _favs(uid).doc(meal.id).set({...meal.toFavoriteMap(), 'savedAt': FieldValue.serverTimestamp()});

  Future<void> removeFavorite(String uid, String mealId) => _favs(uid).doc(mealId).delete();

  // ---------- Users ----------
  Stream<AppUser> userStream(String uid) =>
      _db.collection('users').doc(uid).snapshots().map(AppUser.fromDoc);

  Stream<List<AppUser>> allUsersStream() =>
      _db.collection('users').snapshots().map((s) => s.docs.map(AppUser.fromDoc).toList());

  Future<void> updateProfile(String uid, {String? displayName, String? photoData}) =>
      _db.collection('users').doc(uid).update({
        if (displayName != null) 'displayName': displayName,
        if (photoData != null) 'photoData': photoData,
      });

}
