import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/fields.dart';
import '../../settings/presentation/settings_page.dart';
import 'purchase_list_page.dart';

class CostingPage extends ConsumerWidget {
  const CostingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Costing'), actions: const [SettingsButton()]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('New list'),
          onPressed: () async {
            final name = await askListName(context, title: 'New list', initial: 'Market list');
            if (name == null) return;
            final id = await ref.read(databaseProvider).purchaseDao.create(name);
            if (context.mounted) openPage(context, PurchaseListPage(listId: id));
          },
        ),
        body: AsyncBody(
          value: ref.watch(purchaseListsProvider),
          builder: (lists) => lists.isEmpty
              ? const EmptyState(
                  icon: Icons.shopping_basket_outlined,
                  title: 'No purchase lists yet',
                  message: 'Start a market list to plan your costs and track what you really spent.',
                )
              : ListView(padding: const EdgeInsets.only(bottom: 96), children: [
                  for (final l in lists)
                    ListTile(
                      title: Text(l.list.name),
                      subtitle: Text('${formatDay(l.list.createdAt)}\n'
                          '${l.boughtCount} of ${l.items.length} bought'),
                      isThreeLine: true,
                      trailing: Text(peso(l.estimatedTotal),
                          style: Theme.of(context).textTheme.titleSmall),
                      onTap: () => openPage(context, PurchaseListPage(listId: l.list.id)),
                    ),
                ]),
        ),
      );
}

Future<String?> askListName(
  BuildContext context, {
  required String title,
  required String initial,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _NameDialog(title: title, initial: initial),
    );

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.title, required this.initial});

  final String title;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.title),
        content: Form(
          key: _form,
          child: AppField(
              label: 'List name', controller: _name, required: true, autofocus: true),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, _name.text.trim());
              }
            },
            child: const Text('Save'),
          ),
        ],
      );
}
