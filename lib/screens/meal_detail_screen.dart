import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/meal.dart';
import '../providers/favorites_provider.dart';
import '../providers/meals_provider.dart';
import '../services/meal_api_service.dart';
import '../widgets/state_views.dart';

/// Full recipe: hero image, ingredients and instructions. The list screens only
/// have the short form of a meal, so this screen calls `lookup` for the details.
class MealDetailScreen extends StatefulWidget {
  final Meal meal;
  const MealDetailScreen({super.key, required this.meal});
  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  Meal? _full;
  ApiException? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final meal = widget.meal.isFull ? widget.meal : await context.read<MealsProvider>().lookup(widget.meal.id);
      if (!mounted) return;
      setState(() {
        _full = meal;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final favs = context.watch<FavoritesProvider>();
    final isFav = favs.isFavorite(widget.meal.id);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.meal.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(isFav ? Icons.favorite : Icons.favorite_border,
                  key: ValueKey(isFav), color: isFav ? Colors.red : null),
            ),
            onPressed: () => favs.toggle(widget.meal),
          ),
        ],
      ),
      body: ListView(children: [
        Hero(
          tag: 'meal-${widget.meal.id}',
          child: CachedNetworkImage(
            imageUrl: widget.meal.thumbnail,
            height: 260,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => const SizedBox(height: 260, child: Icon(Icons.restaurant, size: 64)),
          ),
        ),
        if (_loading)
          const Padding(padding: EdgeInsets.all(48), child: LoadingView())
        else if (_error != null)
          SizedBox(height: 300, child: ErrorView(error: _error, onRetry: _load))
        else if (_full != null)
          _Details(meal: _full!),
      ]),
    );
  }
}

class _Details extends StatelessWidget {
  final Meal meal;
  const _Details({required this.meal});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Wrap(spacing: 8, children: [
          if (meal.category != null) Chip(avatar: const Icon(Icons.category, size: 16), label: Text(meal.category!)),
          if (meal.area != null) Chip(avatar: const Icon(Icons.public, size: 16), label: Text(meal.area!)),
        ]),
        const SizedBox(height: 12),
        Text('Ingredients', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        // Wrap (not Row) so long ingredient lists flow onto new lines instead of overflowing.
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final i in meal.ingredients)
            Chip(
              avatar: CachedNetworkImage(imageUrl: i.imageUrl, errorWidget: (_, __, ___) => const Icon(Icons.kitchen, size: 16)),
              label: Text('${i.measure} ${i.name}'.trim()),
            ),
        ]),
        const SizedBox(height: 16),
        Text('Instructions', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(meal.instructions ?? '', style: const TextStyle(height: 1.5)),
      ]),
    );
  }
}
