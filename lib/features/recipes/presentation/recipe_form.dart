import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/line_item.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/photo.dart';
import '../domain/recipe_details.dart';

class RecipeForm extends ConsumerStatefulWidget {
  const RecipeForm({super.key, this.existing});

  final RecipeDetails? existing;

  @override
  ConsumerState<RecipeForm> createState() => _RecipeFormState();
}

class _RecipeFormState extends ConsumerState<RecipeForm> {
  final _form = GlobalKey<FormState>();
  late final Recipe? _recipe = widget.existing?.recipe;
  late final _name = TextEditingController(text: _recipe?.name);
  late final _servings = TextEditingController(text: '${_recipe?.servings ?? 1}');
  late final _steps = TextEditingController(text: _recipe?.steps);
  late String? _photo = _recipe?.photo;
  late int? _productId = _recipe?.productId;
  late final List<({LineInput line, bool checked})> _ingredients = [
    for (final i in widget.existing?.ingredients ?? const <RecipeIngredient>[])
      (
        line: (name: i.name, quantity: i.quantity, unit: i.unit, unitPrice: i.unitPrice),
        checked: i.checked,
      ),
  ];
  bool _submitted = false;

  @override
  void dispose() {
    for (final c in [_name, _servings, _steps]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _editIngredient([int? index]) async {
    final old = index == null ? null : _ingredients[index];
    final line = await showLineItemDialog(
      context,
      title: old == null ? 'Add ingredient' : 'Edit ingredient',
      initial: old?.line,
    );
    if (line == null) return;
    setState(() {
      if (index == null) {
        _ingredients.add((line: line, checked: false));
      } else {
        _ingredients[index] = (line: line, checked: old!.checked);
      }
    });
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    if (!_form.currentState!.validate() || _ingredients.isEmpty) {
      showMessage(context, 'Check the highlighted parts of the recipe.');
      return;
    }
    await ref.read(databaseProvider).recipeDao.save(
      _recipe?.id,
      RecipesCompanion(
        name: Value(_name.text.trim()),
        servings: Value(int.parse(_servings.text.trim())),
        steps: Value(_steps.text.trim()),
        photo: Value(_photo),
        productId: Value(_productId),
      ),
      [
        for (final i in _ingredients)
          RecipeIngredientsCompanion(
            name: Value(i.line.name),
            quantity: Value(i.line.quantity),
            unit: Value(i.line.unit),
            unitPrice: Value(i.line.unitPrice),
            checked: Value(i.checked),
          ),
      ],
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider).value ?? const <Product>[];
    return Scaffold(
      appBar: AppBar(title: Text(_recipe == null ? 'New recipe' : 'Edit recipe')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          AppField(label: 'Name', controller: _name, required: true),
          AppField(
            label: 'Servings',
            controller: _servings,
            required: true,
            keyboardType: TextInputType.number,
            helper: 'How many pieces or portions one batch makes',
            validator: (t) => (int.tryParse(t) ?? 0) > 0 ? null : 'Enter a whole number above 0',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: DropdownButtonFormField<int?>(
              isExpanded: true,
              initialValue: products.any((p) => p.id == _productId) ? _productId : null,
              // Rebuilt once products load, so the saved link shows.
              key: ValueKey(products.length),
              decoration: const InputDecoration(labelText: 'Product in Prices (optional)'),
              items: [
                const DropdownMenuItem(child: Text('Not linked')),
                for (final p in products)
                  DropdownMenuItem(
                      value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis)),
              ],
              onChanged: (id) => _productId = id,
            ),
          ),
          PhotoField(
            photo: _photo,
            fallback: Icons.menu_book_outlined,
            onChanged: (p) => setState(() => _photo = p),
          ),
          const SectionTitle('Ingredients'),
          for (final (index, i) in _ingredients.indexed)
            LineItemTile(
              line: i.line,
              onTap: () => _editIngredient(index),
              onRemove: () => setState(() => _ingredients.removeAt(index)),
            ),
          if (_submitted && _ingredients.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Add at least one ingredient',
                  style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
          OutlinedButton.icon(
            icon: const Icon(Icons.add),
            label: const Text('Add ingredient'),
            onPressed: _editIngredient,
          ),
          const SizedBox(height: 16),
          AppField(
            label: 'Steps',
            controller: _steps,
            maxLines: null,
            helper: 'Write one step per line',
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _save, child: const Text('Save recipe')),
        ]),
      ),
    );
  }
}
