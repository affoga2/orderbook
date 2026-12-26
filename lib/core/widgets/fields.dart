import 'package:flutter/material.dart';

import '../format.dart';
import '../line_item.dart';

/// Text field with the app's spacing; shows an error when [required] and blank.
class AppField extends StatelessWidget {
  const AppField({
    super.key,
    required this.label,
    required this.controller,
    this.required = false,
    this.validator,
    this.keyboardType,
    this.prefix,
    this.maxLines = 1,
    this.autofocus = false,
    this.onChanged,
    this.helper,
  });

  final String label;
  final TextEditingController controller;
  final bool required;
  final String? Function(String)? validator;
  final TextInputType? keyboardType;
  final String? prefix;
  final int? maxLines;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextFormField(
          controller: controller,
          autofocus: autofocus,
          keyboardType: keyboardType ?? (maxLines == 1 ? null : TextInputType.multiline),
          maxLines: maxLines,
          textCapitalization: keyboardType == null
              ? TextCapitalization.sentences
              : TextCapitalization.none,
          onChanged: onChanged,
          decoration: InputDecoration(
              labelText: label, prefixText: prefix, helperText: helper, helperMaxLines: 2),
          validator: (value) {
            final text = value?.trim() ?? '';
            if (text.isEmpty) return required ? 'Enter ${label.toLowerCase()}' : null;
            return validator?.call(text);
          },
        ),
      );
}

const _decimal = TextInputType.numberWithOptions(decimal: true);

class PesoField extends StatelessWidget {
  const PesoField({
    super.key,
    required this.label,
    required this.controller,
    this.required = true,
    this.autofocus = false,
    this.max,
    this.onChanged,
    this.helper,
  });

  final String label;
  final TextEditingController controller;
  final bool required;
  final bool autofocus;

  /// Largest amount allowed, in centavos. Also rules out zero.
  final int? max;
  final ValueChanged<String>? onChanged;
  final String? helper;

  @override
  Widget build(BuildContext context) => AppField(
        label: label,
        controller: controller,
        required: required,
        autofocus: autofocus,
        keyboardType: _decimal,
        prefix: '₱ ',
        onChanged: onChanged,
        helper: helper,
        validator: (text) {
          final amount = parsePeso(text);
          if (amount == null) return 'Enter an amount like 150 or 150.50';
          if (max != null && amount == 0) return 'Enter an amount above zero';
          if (max != null && amount > max!) return "Can't be more than ${peso(max!)}";
          return null;
        },
      );
}

/// Asks for a name, quantity, unit and price. Used by orders, recipes and
/// purchase lists.
Future<LineInput?> showLineItemDialog(
  BuildContext context, {
  required String title,
  LineInput? initial,
}) =>
    showDialog<LineInput>(
      context: context,
      builder: (_) => _LineItemDialog(title: title, initial: initial),
    );

class _LineItemDialog extends StatefulWidget {
  const _LineItemDialog({required this.title, this.initial});

  final String title;
  final LineInput? initial;

  @override
  State<_LineItemDialog> createState() => _LineItemDialogState();
}

class _LineItemDialogState extends State<_LineItemDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.initial?.name);
  late final _quantity =
      TextEditingController(text: formatQuantity(widget.initial?.quantity ?? 1));
  late final _unit = TextEditingController(text: widget.initial?.unit ?? 'pc');
  late final _price = TextEditingController(
      text: widget.initial == null ? '' : pesoInput(widget.initial!.unitPrice));

  @override
  void dispose() {
    for (final c in [_name, _quantity, _unit, _price]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop<LineInput>(context, (
      name: _name.text.trim(),
      quantity: parseQuantity(_quantity.text)!,
      unit: _unit.text.trim(),
      unitPrice: parsePeso(_price.text)!,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final quantity = parseQuantity(_quantity.text);
    final price = parsePeso(_price.text);
    void refresh(String _) => setState(() {});
    return AlertDialog(
      scrollable: true,
      title: Text(widget.title),
      content: Form(
        key: _form,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          AppField(
            label: 'Name',
            controller: _name,
            required: true,
            autofocus: widget.initial == null,
          ),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: AppField(
                label: 'Quantity',
                controller: _quantity,
                required: true,
                keyboardType: _decimal,
                onChanged: refresh,
                validator: (t) => parseQuantity(t) == null ? 'Above zero' : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: AppField(label: 'Unit', controller: _unit, required: true)),
          ]),
          PesoField(label: 'Price per unit', controller: _price, onChanged: refresh),
          const SizedBox(height: 8),
          Text(
            'Subtotal: ${quantity == null || price == null ? '—' : peso(lineTotal(quantity, price))}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}

/// Lines being edited in a form: tap to change, bin to remove.
class LineItemTile extends StatelessWidget {
  const LineItemTile({
    super.key,
    required this.line,
    required this.onTap,
    required this.onRemove,
  });

  final LineInput line;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => ListTile(
        title: Text(line.name),
        subtitle: Text('${formatQuantity(line.quantity)} ${line.unit} × ${peso(line.unitPrice)}'
            ' = ${peso(lineTotal(line.quantity, line.unitPrice))}'),
        onTap: onTap,
        trailing: IconButton(
          tooltip: 'Remove ${line.name}',
          icon: const Icon(Icons.delete_outline),
          onPressed: onRemove,
        ),
      );
}
