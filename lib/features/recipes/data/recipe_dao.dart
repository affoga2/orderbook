import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/database/tables.dart';
import '../domain/recipe_details.dart';

part 'recipe_dao.g.dart';

@DriftAccessor(tables: [Recipes, RecipeIngredients])
class RecipeDao extends DatabaseAccessor<AppDatabase> with _$RecipeDaoMixin {
  RecipeDao(super.db);

  Stream<List<RecipeDetails>> watchAll() =>
      attachedDatabase.watchTables([recipes, recipeIngredients], getAll);

  Future<List<RecipeDetails>> getAll() => transaction(() async {
        final ingredients = await select(recipeIngredients).get();
        final rows = await (select(recipes)
              ..orderBy([(r) => OrderingTerm(expression: r.name.lower())]))
            .get();
        return [
          for (final r in rows)
            RecipeDetails(r, ingredients.where((i) => i.recipeId == r.id).toList()),
        ];
      });

  /// Creates the recipe, or updates [id], replacing its ingredients.
  Future<void> save(
    int? id,
    RecipesCompanion recipe,
    List<RecipeIngredientsCompanion> ingredients,
  ) =>
      transaction(() async {
        final int recipeId;
        if (id == null) {
          recipeId = await into(recipes).insert(recipe);
        } else {
          recipeId = id;
          await (update(recipes)..where((r) => r.id.equals(id))).write(recipe);
          await (delete(recipeIngredients)..where((i) => i.recipeId.equals(id))).go();
        }
        await batch((b) => b.insertAll(recipeIngredients, [
              for (final i in ingredients) i.copyWith(recipeId: Value(recipeId)),
            ]));
      });

  Future<void> setChecked(int ingredientId, bool value) =>
      (update(recipeIngredients)..where((i) => i.id.equals(ingredientId)))
          .write(RecipeIngredientsCompanion(checked: Value(value)));

  Future<void> resetChecklist(int recipeId) =>
      (update(recipeIngredients)..where((i) => i.recipeId.equals(recipeId)))
          .write(const RecipeIngredientsCompanion(checked: Value(false)));

  Future<void> remove(int id) =>
      (delete(recipes)..where((r) => r.id.equals(id))).go();
}
