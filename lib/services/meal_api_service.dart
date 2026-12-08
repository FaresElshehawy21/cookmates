import 'package:dio/dio.dart';
import '../models/meal.dart';

/// The kinds of failures the UI knows how to explain.
enum ApiErrorType { offline, timeout, server, unknown }

/// A friendly exception thrown by [MealApiService]; the UI shows [message]
/// and a Retry button.
class ApiException implements Exception {
  final ApiErrorType type;
  final String message;
  const ApiException(this.type, this.message);
  @override
  String toString() => message;
}

/// Talks to the live TheMealDB REST API (https://www.themealdb.com/api.php)
/// using Dio. Every public method returns typed models (never raw maps).
class MealApiService {
  MealApiService()
      : _dio = Dio(BaseOptions(
          baseUrl: 'https://www.themealdb.com/api/json/v1/1/',
          // Timeouts make the "timeout" error state reachable and testable.
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
        ));

  final Dio _dio;

  /// Search recipes by name, e.g. "arrabiata". Returns [] when nothing matches.
  Future<List<Meal>> searchByName(String query) async {
    final data = await _get('search.php', {'s': query});
    return _parseMeals(data);
  }

  /// All recipe categories (Beef, Chicken, Dessert, ...).
  Future<List<MealCategory>> fetchCategories() async {
    final data = await _get('categories.php');
    final list = (data['categories'] as List?) ?? const [];
    return list.map((e) => MealCategory.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Recipes inside one category (short form: id, name, thumbnail).
  Future<List<Meal>> filterByCategory(String category) async {
    final data = await _get('filter.php', {'c': category});
    return _parseMeals(data);
  }

  /// Recipes that contain a given main ingredient (used by the AI scanner).
  Future<List<Meal>> filterByIngredient(String ingredient) async {
    final data = await _get('filter.php', {'i': ingredient.replaceAll(' ', '_')});
    return _parseMeals(data);
  }

  /// Full details (ingredients + instructions) for one recipe.
  Future<Meal?> lookup(String id) async {
    final data = await _get('lookup.php', {'i': id});
    final meals = _parseMeals(data);
    return meals.isEmpty ? null : meals.first;
  }

  /// A surprise recipe ("What should I cook?").
  Future<Meal?> random() async {
    final data = await _get('random.php');
    final meals = _parseMeals(data);
    return meals.isEmpty ? null : meals.first;
  }

  // ---------------------------------------------------------------------------

  List<Meal> _parseMeals(Map<String, dynamic> data) {
    // The API returns {"meals": null} when there are no results.
    final list = data['meals'];
    if (list == null) return [];
    return (list as List).map((e) => Meal.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// One central place that converts every Dio error into an [ApiException].
  Future<Map<String, dynamic>> _get(String path, [Map<String, dynamic>? query]) async {
    try {
      final res = await _dio.get(path, queryParameters: query);
      final body = res.data;
      if (body is Map<String, dynamic>) return body;
      throw const ApiException(ApiErrorType.server, 'The server sent an unexpected response.');
    } on DioException catch (e) {
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          throw const ApiException(ApiErrorType.timeout, 'The request took too long. Please try again.');
        case DioExceptionType.connectionError:
          throw const ApiException(ApiErrorType.offline, 'You appear to be offline. Check your connection.');
        case DioExceptionType.badResponse:
          throw ApiException(ApiErrorType.server, 'Server error (${e.response?.statusCode}).');
        default:
          throw const ApiException(ApiErrorType.unknown, 'Something went wrong. Please try again.');
      }
    }
  }
}
