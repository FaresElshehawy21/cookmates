import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../services/firestore_service.dart';

/// Real-time favourites for the signed-in user (Firestore snapshot stream).
class FavoritesProvider extends ChangeNotifier {
  final FirestoreService _fs = FirestoreService();
  StreamSubscription<List<Meal>>? _sub;
  String? _uid;
  List<Meal> favorites = [];

  /// Called by ChangeNotifierProxyProvider whenever the logged-in user changes.
  void bindUser(String? uid) {
    if (uid == _uid) return;
    _uid = uid;
    _sub?.cancel();
    favorites = [];
    if (uid != null) {
      _sub = _fs.favoritesStream(uid).listen((list) {
        favorites = list;
        notifyListeners();
      });
    }
    notifyListeners();
  }

  bool isFavorite(String mealId) => favorites.any((m) => m.id == mealId);

  Future<void> toggle(Meal meal) async {
    if (_uid == null) return;
    isFavorite(meal.id) ? await _fs.removeFavorite(_uid!, meal.id) : await _fs.addFavorite(_uid!, meal);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
