import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo.dart';
import '../../settings/presentation/settings_page.dart';
import 'product_form.dart';

class PricesPage extends ConsumerStatefulWidget {
  const PricesPage({super.key});

  @override
  ConsumerState<PricesPage> createState() => _PricesPageState();
}

class _PricesPageState extends ConsumerState<PricesPage> {
  String _search = '';
  String? _category;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Prices'), actions: const [SettingsButton()]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.add),
          label: const Text('New product'),
          onPressed: () => openPage(context, const ProductForm()),
        ),
        body: AsyncBody(value: ref.watch(productsProvider), builder: _content),
      );

  Widget _content(List<Product> products) {
    if (products.isEmpty) {
      return const EmptyState(
        icon: Icons.sell_outlined,
        title: 'No products yet',
        message: 'Add what you sell and its price. You can then pick it when you take an order.',
      );
    }
    final categories = {for (final p in products) p.category}.toList()..sort();
    // The chosen category may be gone after an edit.
    final category = categories.contains(_category) ? _category : null;
    final shown = products
        .where((p) =>
            (category == null || p.category == category) &&
            p.name.toLowerCase().contains(_search))
        .toList();
    return Column(children: [
      SearchField(
        hint: 'Search products',
        onChanged: (s) => setState(() => _search = s.trim().toLowerCase()),
      ),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final c in [null, ...categories])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(c ?? 'All'),
                  selected: category == c,
                  onSelected: (_) => setState(() => _category = c),
                ),
              ),
          ],
        ),
      ),
      Expanded(
        child: shown.isEmpty
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'No matches',
                message: 'Try another word or category.',
              )
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final p = shown[i];
                  return ListTile(
                    leading: PhotoThumb(p.photo, fallback: Icons.sell_outlined),
                    title: Text(p.name),
                    subtitle: Text(p.category),
                    trailing: Text('${peso(p.price)} / ${p.unit}',
                        style: Theme.of(context).textTheme.titleSmall),
                    onTap: () => openPage(context, ProductForm(product: p)),
                  );
                },
              ),
      ),
    ]);
  }
}
