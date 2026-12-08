import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/favorites_provider.dart';
import '../widgets/meal_card.dart';
import '../widgets/state_views.dart';

/// Real-time list of the user's saved recipes (Cloud Firestore stream).
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavoritesProvider>().favorites;
    return Scaffold(
      appBar: AppBar(title: const Text('Favorites')),
      body: favs.isEmpty
          ? const EmptyView(icon: Icons.favorite_border, message: 'No favorites yet.\nTap the heart on a recipe to save it.')
          : MealGrid(meals: favs),
    );
  }
}
