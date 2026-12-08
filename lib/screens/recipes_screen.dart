import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/meals_provider.dart';
import '../widgets/meal_card.dart';
import '../widgets/state_views.dart';
import 'meal_detail_screen.dart';

/// Search + category chips + grid. Handles loading / empty / error (with Retry).
class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key});
  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _surprise() async {
    final provider = context.read<MealsProvider>();
    try {
      final meal = await provider.random();
      if (meal != null && mounted) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => MealDetailScreen(meal: meal)));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<MealsProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipes'),
        actions: [IconButton(tooltip: 'Surprise me', icon: const Icon(Icons.casino), onPressed: _surprise)],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onSubmitted: p.search,
            decoration: InputDecoration(
              hintText: 'Search recipes (e.g. pasta)',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(28)),
              suffixIcon: IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _search.clear();
                  p.search('');
                },
              ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: p.categories.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final c = p.categories[i];
              return ChoiceChip(
                label: Text(c.name),
                selected: p.query.isEmpty && p.selectedCategory == c.name,
                onSelected: (_) {
                  _search.clear();
                  p.selectCategory(c.name);
                },
              );
            },
          ),
        ),
        Expanded(
          // Cross-fade between states for a smooth feel.
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: switch (p.status) {
              LoadStatus.loading => const LoadingView(key: ValueKey('loading')),
              LoadStatus.error => ErrorView(key: const ValueKey('error'), error: p.error, onRetry: p.retry),
              LoadStatus.empty => const EmptyView(key: ValueKey('empty'), icon: Icons.search_off, message: 'No recipes found.\nTry another search.'),
              LoadStatus.loaded => MealGrid(key: ValueKey('grid-${p.selectedCategory}-${p.query}'), meals: p.meals),
            },
          ),
        ),
      ]),
    );
  }
}
