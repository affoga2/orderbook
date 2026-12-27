import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/line_item.dart';
import '../../../core/notifications/reminder_service.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/picker_sheet.dart';
import '../../customers/presentation/customer_form.dart';
import '../domain/order_details.dart';
import 'order_widgets.dart';

typedef _Item = ({int? productId, LineInput line});

class OrderForm extends ConsumerStatefulWidget {
  const OrderForm({super.key, this.existing, this.customer, this.day});

  final OrderDetails? existing;
  final Customer? customer;
  final DateTime? day;

  @override
  ConsumerState<OrderForm> createState() => _OrderFormState();
}

class _OrderFormState extends ConsumerState<OrderForm> {
  final _form = GlobalKey<FormState>();
  late final Order? _order = widget.existing?.order;
  late Customer? _customer = widget.existing?.customer ?? widget.customer;
  late DateTime _when = _order?.scheduledAt ?? _defaultTime();
  late Fulfilment _fulfilment = _order?.fulfilment ?? Fulfilment.pickup;
  late OrderStatus _status = _order?.status ?? OrderStatus.pending;
  late final _fee = TextEditingController(
      text: (_order?.deliveryFee ?? 0) == 0 ? '' : pesoInput(_order!.deliveryFee));
  late final _notes = TextEditingController(text: _order?.notes);
  late final List<_Item> _items = [
    for (final i in widget.existing?.items ?? const <OrderItem>[])
      (
        productId: i.productId,
        line: (name: i.name, quantity: i.quantity, unit: i.unit, unitPrice: i.unitPrice),
      ),
  ];
  late final Set<int> _reminders = _order == null
      ? {1440}
      : widget.existing!.reminders.map((r) => r.minutesBefore).toSet();
  bool _submitted = false;
  bool _saving = false;

  /// The next full hour, on the day picked in the calendar if there is one.
  DateTime _defaultTime() {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day, now.hour + 1);
    final day = widget.day;
    if (day == null || !day.isAfter(now)) return next;
    return DateTime(day.year, day.month, day.day, 10);
  }

  @override
  void dispose() {
    _fee.dispose();
    _notes.dispose();
    super.dispose();
  }

  int get _deliveryFee =>
      _fulfilment == Fulfilment.delivery ? parsePeso(_fee.text) ?? 0 : 0;

  int get _total =>
      _deliveryFee +
      _items.fold(0, (sum, i) => sum + lineTotal(i.line.quantity, i.line.unitPrice));

  Future<void> _pickCustomer() async {
    final picked = await showPicker<Customer>(
      context,
      title: 'Choose a customer',
      provider: customersProvider,
      label: (c) => c.name,
      detail: (c) => c.phone ?? 'No phone number',
      emptyMessage: 'No customers yet. Add your first one above.',
      addLabel: 'Add new customer',
      onAdd: (context) => openPage<Customer>(context, const CustomerForm()),
    );
    if (picked != null) setState(() => _customer = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(2020),
      lastDate: DateTime(DateTime.now().year + 5, 12, 31),
    );
    if (picked == null) return;
    setState(() => _when =
        DateTime(picked.year, picked.month, picked.day, _when.hour, _when.minute));
  }

  Future<void> _pickTime() async {
    final picked =
        await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (picked == null) return;
    setState(() => _when =
        DateTime(_when.year, _when.month, _when.day, picked.hour, picked.minute));
  }

  Future<void> _addFromPrices() async {
    final product = await showPicker<Product>(
      context,
      title: 'Choose a product',
      provider: productsProvider,
      label: (p) => p.name,
      detail: (p) => '${peso(p.price)} / ${p.unit}',
      emptyMessage: 'No products yet. Add them in the Prices tab, or use a custom item.',
    );
    if (product == null || !mounted) return;
    final line = await showLineItemDialog(context, title: 'Add item', initial: (
      name: product.name,
      quantity: 1,
      unit: product.unit,
      unitPrice: product.price,
    ));
    if (line != null) setState(() => _items.add((productId: product.id, line: line)));
  }

  Future<void> _addCustom() async {
    final line = await showLineItemDialog(context, title: 'Custom item');
    if (line != null) setState(() => _items.add((productId: null, line: line)));
  }

  Future<void> _editItem(int index) async {
    final old = _items[index];
    final line = await showLineItemDialog(context, title: 'Edit item', initial: old.line);
    if (line != null) {
      setState(() => _items[index] = (productId: old.productId, line: line));
    }
  }

  Future<void> _save() async {
    setState(() => _submitted = true);
    final valid = _form.currentState!.validate();
    if (!valid || _customer == null || _items.isEmpty) {
      showMessage(context, 'Check the highlighted parts of the order.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(databaseProvider).orderDao.save(
            id: _order?.id,
            order: OrdersCompanion(
              customerId: Value(_customer!.id),
              scheduledAt: Value(_when),
              status: Value(_status),
              handedOver: Value(_status == OrderStatus.done),
              fulfilment: Value(_fulfilment),
              deliveryFee: Value(_deliveryFee),
              notes: Value(emptyToNull(_notes.text)),
            ),
            items: [
              for (final i in _items)
                OrderItemsCompanion(
                  productId: Value(i.productId),
                  name: Value(i.line.name),
                  quantity: Value(i.line.quantity),
                  unit: Value(i.line.unit),
                  unitPrice: Value(i.line.unitPrice),
                ),
            ],
            reminderMinutes: _reminders,
          );
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      showMessage(context, "Couldn't save the order: $e");
      return;
    }
    final allowed = await ref.read(reminderServiceProvider).requestPermission();
    if (!mounted) return;
    showMessage(
        context,
        allowed
            ? 'Order saved'
            : 'Order saved. Turn on notifications in phone settings to hear when it is due.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    final now = DateTime.now();
    bool isPast(int minutes) => _when.subtract(Duration(minutes: minutes)).isBefore(now);

    return Scaffold(
      appBar: AppBar(title: Text(_order == null ? 'New order' : 'Edit order')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
              child: Text('Total ${peso(_total)}',
                  style: Theme.of(context).textTheme.titleLarge),
            ),
            FilledButton(
                onPressed: _saving ? null : _save, child: const Text('Save order')),
          ]),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(_customer?.name ?? 'Choose a customer'),
            subtitle: _submitted && _customer == null
                ? Text('An order needs a customer', style: TextStyle(color: error))
                : Text(_customer?.phone ?? 'Pick from your list or add new'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _pickCustomer,
          ),
          ListTile(
            leading: const Icon(Icons.event_outlined),
            title: Text(formatDay(_when)),
            subtitle: const Text('Date'),
            onTap: _pickDate,
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(formatTime(_when)),
            subtitle: const Text('Time'),
            onTap: _pickTime,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SegmentedButton(
                segments: const [
                  ButtonSegment(value: Fulfilment.pickup, label: Text('Pickup')),
                  ButtonSegment(value: Fulfilment.delivery, label: Text('Delivery')),
                ],
                selected: {_fulfilment},
                onSelectionChanged: (s) => setState(() => _fulfilment = s.single),
              ),
              if (_fulfilment == Fulfilment.delivery)
                PesoField(
                  label: 'Delivery fee',
                  controller: _fee,
                  required: false,
                  helper: 'Leave blank if delivery is free',
                  onChanged: (_) => setState(() {}),
                ),
            ]),
          ),
          const SectionTitle('Items'),
          for (final (index, item) in _items.indexed)
            LineItemTile(
              line: item.line,
              onTap: () => _editItem(index),
              onRemove: () => setState(() => _items.removeAt(index)),
            ),
          if (_submitted && _items.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Add at least one item', style: TextStyle(color: error)),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 12, runSpacing: 8, children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.sell_outlined),
                label: const Text('From prices'),
                onPressed: _addFromPrices,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Custom item'),
                onPressed: _addCustom,
              ),
            ]),
          ),
          const SectionTitle('Remind me'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 4, children: [
                for (final MapEntry(key: minutes, value: label) in reminderChoices.entries)
                  FilterChip(
                    label: Text(label),
                    selected: _reminders.contains(minutes) && !isPast(minutes),
                    onSelected: isPast(minutes)
                        ? null
                        : (on) => setState(() =>
                            on ? _reminders.add(minutes) : _reminders.remove(minutes)),
                  ),
              ]),
              const Text('It also rings when the order is due.'),
              if (reminderChoices.keys.any(isPast))
                const Text('Greyed-out times have already passed.'),
            ]),
          ),
          const SectionTitle('Status'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, runSpacing: 4, children: [
              for (final s in OrderStatus.values)
                ChoiceChip(
                  label: Text(statusLabels[s]!),
                  selected: _status == s,
                  onSelected: (_) => setState(() => _status = s),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: AppField(label: 'Notes', controller: _notes, maxLines: null),
          ),
        ]),
      ),
    );
  }
}
