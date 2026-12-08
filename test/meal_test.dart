import 'package:flutter_test/flutter_test.dart';
import 'package:cookmates/models/meal.dart';

/// Unit test for the fromJson parsing logic (part of the testing section of the report).
void main() {
  test('Meal.fromJson collects non-empty ingredients only', () {
    final meal = Meal.fromJson({
      'idMeal': '1',
      'strMeal': 'Test Pasta',
      'strMealThumb': 'http://x/y.jpg',
      'strInstructions': 'Cook it.',
      'strIngredient1': 'Penne',
      'strMeasure1': '200g',
      'strIngredient2': '',
      'strMeasure2': '',
    });
    expect(meal.name, 'Test Pasta');
    expect(meal.ingredients.length, 1);
    expect(meal.ingredients.first.name, 'Penne');
    expect(meal.isFull, true);
  });

  test('Short-form meal (from filter endpoint) is not full', () {
    final meal = Meal.fromJson({'idMeal': '2', 'strMeal': 'X', 'strMealThumb': ''});
    expect(meal.isFull, false);
  });
}
