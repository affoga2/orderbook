import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/line_item.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo.dart';
import '../domain/recipe_details.dart';
import 'recipe_form.dart';
import 'recipes_page.dart';

class RecipeDetailPage extends ConsumerWidget {
  const RecipeDetailPage({super.key, required this.recipeId});

  final int recipeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recipes = ref.watch(recipesProvider);
    final details = recipes.value?.where((r) => r.recipe.id == recipeId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Recipe'),
        actions: [
          if (details != null) ...[
            IconButton(
              tooltip: 'Edit recipe',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openPage(context, RecipeForm(existing: details)),
            ),
            IconButton(
              tooltip: 'Delete recipe',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                final dao = ref.read(databaseProvider).recipeDao;
                if (!await confirmDelete(context, details.recipe.name) ||
                    !context.mounted) {
                  return;
                }
                Navigator.pop(context);
                await dao.remove(recipeId);
              },
            ),
          ],
        ],
      ),
      body: AsyncBody(
        value: recipes,
        builder: (_) => details == null
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'Recipe not found',
                message: 'It may have been deleted.',
              )
            : _Body(details),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body(this.d);

  final RecipeDetails d;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dao = ref.watch(databaseProvider).recipeDao;
    final text = Theme.of(context).textTheme;
    final product = ref
        .watch(productsProvider)
        .value
        ?.where((p) => p.id == d.recipe.productId)
        .firstOrNull;
    final ticked = d.ingredients.where((i) => i.checked).length;

    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Row(children: [
          if (d.recipe.photo != null) ...[
            PhotoThumb(d.recipe.photo, fallback: Icons.menu_book_outlined, size: 88),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.recipe.name, style: text.headlineSmall),
              Text('Makes ${servings(d.recipe.servings)}', style: text.bodyLarge),
            ]),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(children: [
          AmountRow('Ingredient cost', peso(d.totalCost)),
          AmountRow('Cost per serving', peso(d.costPerServing), bold: true),
          if (product != null)
            AmountRow('Sells as ${product.name}', '${peso(product.price)} / ${product.unit}'),
        ]),
      ),
      SectionTitle(
        'Ingredients ($ticked of ${d.ingredients.length} ready)',
        trailing: TextButton(
          onPressed: ticked == 0 ? null : () => dao.resetChecklist(d.recipe.id),
          child: const Text('Reset checklist'),
        ),
      ),
      for (final i in d.ingredients)
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          title: Text('${formatQuantity(i.quantity)} ${i.unit} ${i.name}',
              style: i.checked
                  ? const TextStyle(decoration: TextDecoration.lineThrough)
                  : null),
          secondary: Text(peso(lineTotal(i.quantity, i.unitPrice))),
          value: i.checked,
          onChanged: (v) => dao.setChecked(i.id, v!),
        ),
      const SectionTitle('Steps'),
      if (d.steps.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('No steps written yet. Edit the recipe to add them.'),
        ),
      for (final (i, step) in d.steps.indexed)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 32, child: Text('${i + 1}.', style: text.bodyLarge)),
            Expanded(child: Text(step, style: text.bodyLarge)),
          ]),
        ),
    ]);
  }
}
