import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/photo.dart';

class ProductForm extends ConsumerStatefulWidget {
  const ProductForm({super.key, this.product});

  final Product? product;

  @override
  ConsumerState<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends ConsumerState<ProductForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _category = TextEditingController(text: widget.product?.category);
  late final _unit = TextEditingController(text: widget.product?.unit ?? 'pc');
  late final _price = TextEditingController(
      text: widget.product == null ? '' : pesoInput(widget.product!.price));
  late final _notes = TextEditingController(text: widget.product?.notes);
  late String? _photo = widget.product?.photo;

  @override
  void dispose() {
    for (final c in [_name, _category, _unit, _price, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref.read(databaseProvider).productDao.save(
          widget.product?.id,
          ProductsCompanion(
            name: Value(_name.text.trim()),
            category: Value(_category.text.trim()),
            unit: Value(_unit.text.trim()),
            price: Value(parsePeso(_price.text)!),
            notes: Value(emptyToNull(_notes.text)),
            photo: Value(_photo),
          ),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _delete() async {
    final sure = await confirmDelete(context, widget.product!.name,
        detail: 'Past orders keep their items and prices.');
    if (!sure) return;
    await ref.read(databaseProvider).productDao.remove(widget.product!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final categories = {
      for (final p in ref.watch(productsProvider).value ?? const <Product>[]) p.category,
    }.toList()
      ..sort();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.product == null ? 'New product' : 'Edit product'),
        actions: [
          if (widget.product != null)
            IconButton(
              tooltip: 'Delete product',
              icon: const Icon(Icons.delete_outline),
              onPressed: _delete,
            ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          AppField(label: 'Name', controller: _name, required: true),
          AppField(label: 'Category', controller: _category, required: true),
          Wrap(spacing: 8, children: [
            for (final c in categories)
              ActionChip(label: Text(c), onPressed: () => _category.text = c),
          ]),
          PesoField(label: 'Selling price', controller: _price),
          AppField(
            label: 'Unit',
            controller: _unit,
            required: true,
            helper: 'For example pc, box, dozen or kg',
          ),
          AppField(label: 'Notes', controller: _notes, maxLines: null),
          const SizedBox(height: 8),
          PhotoField(
            photo: _photo,
            fallback: Icons.sell_outlined,
            onChanged: (p) => setState(() => _photo = p),
          ),
          const SizedBox(height: 24),
          FilledButton(onPressed: _save, child: const Text('Save product')),
        ]),
      ),
    );
  }
}
