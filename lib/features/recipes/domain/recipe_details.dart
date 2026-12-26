import '../../../core/database/database.dart';
import '../../../core/line_item.dart';

class RecipeDetails {
  const RecipeDetails(this.recipe, this.ingredients);

  final Recipe recipe;
  final List<RecipeIngredient> ingredients;

  int get totalCost =>
      ingredients.fold(0, (sum, i) => sum + lineTotal(i.quantity, i.unitPrice));

  /// Rounded to the nearest centavo.
  int get costPerServing => (totalCost / recipe.servings).round();

  List<String> get steps => recipe.steps
      .split('\n')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
}
