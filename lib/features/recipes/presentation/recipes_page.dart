import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo.dart';
import '../../settings/presentation/settings_page.dart';
import 'recipe_detail_page.dart';
import 'recipe_form.dart';

class RecipesPage extends ConsumerWidget {
  const RecipesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Recipes'), actions: const [SettingsButton()]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('New recipe'),
          onPressed: () => openPage(context, const RecipeForm()),
        ),
        body: AsyncBody(
          value: ref.watch(recipesProvider),
          builder: (recipes) => recipes.isEmpty
              ? const EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'No recipes yet',
                  message: 'Add a recipe with its ingredients to see what each serving costs you.',
                )
              : ListView(padding: const EdgeInsets.only(bottom: 96), children: [
                  for (final r in recipes)
                    ListTile(
                      leading:
                          PhotoThumb(r.recipe.photo, fallback: Icons.menu_book_outlined),
                      title: Text(r.recipe.name),
                      subtitle: Text(servings(r.recipe.servings)),
                      trailing: Text('${peso(r.costPerServing)} each',
                          style: Theme.of(context).textTheme.titleSmall),
                      onTap: () =>
                          openPage(context, RecipeDetailPage(recipeId: r.recipe.id)),
                    ),
                ]),
        ),
      );
}

String servings(int n) => n == 1 ? '1 serving' : '$n servings';
