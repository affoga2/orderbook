import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/picker_sheet.dart';
import '../../recipes/domain/recipe_details.dart';
import '../domain/purchase_details.dart';
import 'costing_page.dart';

enum _Action { rename, duplicate, delete }

class PurchaseListPage extends ConsumerWidget {
  const PurchaseListPage({super.key, required this.listId});

  final int listId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lists = ref.watch(purchaseListsProvider);
    final d = lists.value?.where((l) => l.list.id == listId).firstOrNull;
    final dao = ref.watch(databaseProvider).purchaseDao;
    return Scaffold(
      appBar: AppBar(
        title: Text(d?.list.name ?? 'Purchase list'),
        actions: [
          if (d != null)
            PopupMenuButton<_Action>(
              tooltip: 'List options',
              onSelected: (action) => _run(context, ref, d, action),
              itemBuilder: (_) => const [
                PopupMenuItem(value: _Action.rename, child: Text('Rename')),
                PopupMenuItem(value: _Action.duplicate, child: Text('Duplicate')),
                PopupMenuItem(value: _Action.delete, child: Text('Delete')),
              ],
            ),
        ],
      ),
      bottomNavigationBar: d == null ? null : _Totals(d),
      body: AsyncBody(
        value: lists,
        builder: (_) {
          if (d == null) {
            return const EmptyState(
              icon: Icons.search_off,
              title: 'List not found',
              message: 'It may have been deleted.',
            );
          }
          return ListView(padding: const EdgeInsets.only(bottom: 16), children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(spacing: 12, runSpacing: 8, children: [
                FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                  onPressed: () async {
                    final line = await showLineItemDialog(context, title: 'Add item');
                    if (line != null) await dao.addItems(listId, [line]);
                  },
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.menu_book_outlined),
                  label: const Text('From recipe'),
                  onPressed: () => _addRecipe(context, ref),
                ),
              ]),
            ),
            if (d.items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('This list is empty. Add items one by one, or bring in '
                    "a recipe's ingredients."),
              ),
            for (final i in d.items) _ItemTile(i),
          ]);
        },
      ),
    );
  }

  Future<void> _addRecipe(BuildContext context, WidgetRef ref) async {
    final recipe = await showPicker<RecipeDetails>(
      context,
      title: 'Add ingredients from',
      provider: recipesProvider,
      label: (r) => r.recipe.name,
      detail: (r) => '${r.ingredients.length} ingredients · ${peso(r.totalCost)}',
      emptyMessage: 'No recipes yet. Add them in the Recipes tab.',
    );
    if (recipe == null) return;
    await ref.read(databaseProvider).purchaseDao.addItems(listId, [
      for (final i in recipe.ingredients)
        (name: i.name, quantity: i.quantity, unit: i.unit, unitPrice: i.unitPrice),
    ]);
  }

  Future<void> _run(
      BuildContext context, WidgetRef ref, PurchaseDetails d, _Action action) async {
    final dao = ref.read(databaseProvider).purchaseDao;
    switch (action) {
      case _Action.rename:
        final name =
            await askListName(context, title: 'Rename list', initial: d.list.name);
        if (name != null) await dao.rename(listId, name);
      case _Action.duplicate:
        final id = await dao.duplicate(d);
        if (!context.mounted) return;
        showMessage(context, 'List duplicated');
        await Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => PurchaseListPage(listId: id)));
      case _Action.delete:
        final sure = await confirmDelete(context, d.list.name,
            detail: 'What you spent on it also leaves your expenses.');
        if (!sure || !context.mounted) return;
        Navigator.pop(context);
        await dao.remove(listId);
    }
  }
}

class _ItemTile extends ConsumerWidget {
  const _ItemTile(this.item);

  final PurchaseItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dao = ref.watch(databaseProvider).purchaseDao;
    final i = item;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      ListTile(
        leading: Checkbox(
          semanticLabel: 'Bought ${i.name}',
          value: i.bought,
          onChanged: (v) => dao.updateItem(i.id, PurchaseItemsCompanion(bought: Value(v!))),
        ),
        title: Text(i.name),
        subtitle: Text('${formatQuantity(i.quantity)} ${i.unit} × ${peso(i.unitPrice)}'
            ' = ${peso(i.estimated)}'),
        onTap: () async {
          final line = await showLineItemDialog(context, title: 'Edit item', initial: (
            name: i.name,
            quantity: i.quantity,
            unit: i.unit,
            unitPrice: i.unitPrice,
          ));
          if (line == null) return;
          await dao.updateItem(
            i.id,
            PurchaseItemsCompanion(
              name: Value(line.name),
              quantity: Value(line.quantity),
              unit: Value(line.unit),
              unitPrice: Value(line.unitPrice),
            ),
          );
        },
        trailing: IconButton(
          tooltip: 'Delete ${i.name}',
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (await confirmDelete(context, i.name)) await dao.removeItem(i.id);
          },
        ),
      ),
      if (i.bought)
        Padding(
          padding: const EdgeInsets.only(left: 64, bottom: 8),
          child: TextButton.icon(
            icon: const Icon(Icons.edit_outlined, size: 18),
            label: Text('Paid ${peso(i.actual)}'),
            onPressed: () => showDialog<void>(
                context: context, builder: (_) => _ActualDialog(i)),
          ),
        ),
    ]);
  }
}

class _ActualDialog extends ConsumerStatefulWidget {
  const _ActualDialog(this.item);

  final PurchaseItem item;

  @override
  ConsumerState<_ActualDialog> createState() => _ActualDialogState();
}

class _ActualDialogState extends ConsumerState<_ActualDialog> {
  final _form = GlobalKey<FormState>();
  late final _amount = TextEditingController(text: pesoInput(widget.item.actual));

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Paid for ${widget.item.name}'),
        content: Form(
          key: _form,
          child: PesoField(
            label: 'Total paid',
            controller: _amount,
            autofocus: true,
            helper: 'For all ${formatQuantity(widget.item.quantity)} ${widget.item.unit}. '
                'Estimate was ${peso(widget.item.estimated)}',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              if (!_form.currentState!.validate()) return;
              await ref.read(databaseProvider).purchaseDao.updateItem(widget.item.id,
                  PurchaseItemsCompanion(actualPaid: Value(parsePeso(_amount.text))));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      );
}

class _Totals extends StatelessWidget {
  const _Totals(this.d);

  final PurchaseDetails d;

  @override
  Widget build(BuildContext context) {
    final over = d.overBudget;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            AmountRow('Estimated total', peso(d.estimatedTotal), bold: true),
            AmountRow('Actual spent (${d.boughtCount} of ${d.items.length})',
                peso(d.actualTotal), bold: true),
            if (over != 0)
              AmountRow(
                over > 0 ? 'Over estimate so far' : 'Under estimate so far',
                peso(over.abs()),
                color: over > 0 ? Theme.of(context).colorScheme.error : null,
              ),
          ]),
        ),
      ),
    );
  }
}
