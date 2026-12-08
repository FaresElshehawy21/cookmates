/// Strongly typed model for a recipe returned by TheMealDB API.
/// The API has two shapes: a *short* one (id, name, thumb) from filter
/// endpoints and a *full* one from lookup/search endpoints. One class handles both.
class Meal {
  final String id;
  final String name;
  final String thumbnail;
  final String? category;
  final String? area;
  final String? instructions;
  final String? youtubeUrl;
  final List<Ingredient> ingredients;

  const Meal({
    required this.id,
    required this.name,
    required this.thumbnail,
    this.category,
    this.area,
    this.instructions,
    this.youtubeUrl,
    this.ingredients = const [],
  });

  /// True when this object came from a "lookup" call and has the full details.
  bool get isFull => instructions != null;

  factory Meal.fromJson(Map<String, dynamic> json) {
    // The API flattens ingredients into strIngredient1..20 / strMeasure1..20.
    final items = <Ingredient>[];
    for (var i = 1; i <= 20; i++) {
      final name = (json['strIngredient$i'] as String?)?.trim();
      final measure = (json['strMeasure$i'] as String?)?.trim();
      if (name != null && name.isNotEmpty) {
        items.add(Ingredient(name: name, measure: measure ?? ''));
      }
    }
    return Meal(
      id: json['idMeal'] as String,
      name: json['strMeal'] as String? ?? 'Unknown',
      thumbnail: json['strMealThumb'] as String? ?? '',
      category: json['strCategory'] as String?,
      area: json['strArea'] as String?,
      instructions: json['strInstructions'] as String?,
      youtubeUrl: json['strYoutube'] as String?,
      ingredients: items,
    );
  }

  /// Used when saving a favourite into Firestore (we only store the short form).
  Map<String, dynamic> toFavoriteMap() => {
        'id': id,
        'name': name,
        'thumbnail': thumbnail,
      };

  factory Meal.fromFavoriteMap(Map<String, dynamic> m) => Meal(
        id: m['id'] as String,
        name: m['name'] as String? ?? '',
        thumbnail: m['thumbnail'] as String? ?? '',
      );
}

class Ingredient {
  final String name;
  final String measure;
  const Ingredient({required this.name, required this.measure});

  String get imageUrl =>
      'https://www.themealdb.com/images/ingredients/${Uri.encodeComponent(name)}-Small.png';
}

/// A recipe category such as "Seafood" or "Dessert".
class MealCategory {
  final String id;
  final String name;
  final String thumbnail;
  const MealCategory({required this.id, required this.name, required this.thumbnail});

  factory MealCategory.fromJson(Map<String, dynamic> json) => MealCategory(
        id: json['idCategory'] as String,
        name: json['strCategory'] as String,
        thumbnail: json['strCategoryThumb'] as String? ?? '',
      );
}
