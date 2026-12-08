import 'package:flutter/foundation.dart';
import '../models/meal.dart';
import '../services/meal_api_service.dart';

/// The four UI states every API screen must handle.
enum LoadStatus { loading, loaded, empty, error }

/// Holds the recipe list shown on the Recipes tab.
/// The screen only reads [status]/[meals]/[error]; it never talks to the API.
class MealsProvider extends ChangeNotifier {
  MealsProvider() {
    loadCategories();
    selectCategory('Beef'); // sensible default so the screen is never blank
  }

  final MealApiService _api = MealApiService();

  List<MealCategory> categories = [];
  List<Meal> meals = [];
  LoadStatus status = LoadStatus.loading;
  ApiException? error;
  String selectedCategory = 'Beef';
  String query = '';

  /// Remembers the last request so the Retry button can simply run it again.
  Future<void> Function()? _lastRequest;

  Future<void> _load(Future<List<Meal>> Function() request) async {
    _lastRequest = () => _load(request);
    status = LoadStatus.loading;
    error = null;
    notifyListeners();
    try {
      meals = await request();
      status = meals.isEmpty ? LoadStatus.empty : LoadStatus.loaded;
    } on ApiException catch (e) {
      error = e;
      status = LoadStatus.error;
    } catch (_) {
      error = const ApiException(ApiErrorType.unknown, 'Something went wrong.');
      status = LoadStatus.error;
    }
    notifyListeners();
  }

  Future<void> loadCategories() async {
    try {
      categories = await _api.fetchCategories();
      notifyListeners();
    } catch (_) {/* chips are optional; recipes list shows its own error */}
  }

  Future<void> selectCategory(String name) {
    selectedCategory = name;
    query = '';
    return _load(() => _api.filterByCategory(name));
  }

  Future<void> search(String text) {
    query = text.trim();
    if (query.isEmpty) return selectCategory(selectedCategory);
    return _load(() => _api.searchByName(query));
  }

  /// Used by the "Retry" button.
  Future<void> retry() => _lastRequest?.call() ?? selectCategory(selectedCategory);

  // Direct (stateless) calls used by other screens -------------------------
  Future<Meal?> lookup(String id) => _api.lookup(id);
  Future<Meal?> random() => _api.random();
  Future<List<Meal>> byIngredient(String ingredient) => _api.filterByIngredient(ingredient);
}
