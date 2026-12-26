import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/widgets/fields.dart';

/// Adds or edits a customer; pops with the saved customer.
class CustomerForm extends ConsumerStatefulWidget {
  const CustomerForm({super.key, this.customer});

  final Customer? customer;

  @override
  ConsumerState<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends ConsumerState<CustomerForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.customer?.name);
  late final _phone = TextEditingController(text: widget.customer?.phone);
  late final _email = TextEditingController(text: widget.customer?.email);
  late final _address = TextEditingController(text: widget.customer?.address);
  late final _notes = TextEditingController(text: widget.customer?.notes);
  late CustomerTag _tag = widget.customer?.tag ?? CustomerTag.newCustomer;

  @override
  void dispose() {
    for (final c in [_name, _phone, _email, _address, _notes]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final saved = await ref.read(databaseProvider).customerDao.save(
          widget.customer?.id,
          CustomersCompanion(
            name: Value(_name.text.trim()),
            phone: Value(emptyToNull(_phone.text)),
            email: Value(emptyToNull(_email.text)),
            address: Value(emptyToNull(_address.text)),
            notes: Value(emptyToNull(_notes.text)),
            tag: Value(_tag),
          ),
        );
    if (mounted) Navigator.pop(context, saved);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(widget.customer == null ? 'New customer' : 'Edit customer')),
        body: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            AppField(label: 'Name', controller: _name, required: true),
            AppField(
              label: 'Phone',
              controller: _phone,
              keyboardType: TextInputType.phone,
              validator: (t) => RegExp(r'^\+?[\d\s()-]{7,20}$').hasMatch(t)
                  ? null
                  : 'Enter a phone number like 0917 123 4567',
            ),
            AppField(
              label: 'Email',
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              // One address only: a comma would add a second recipient.
              validator: (t) => RegExp(r'^[^\s@,;<>]+@[^\s@,;<>]+\.[^\s@,;<>]+$').hasMatch(t)
                  ? null
                  : 'Enter an email like ana@example.com',
            ),
            AppField(label: 'Address', controller: _address, maxLines: null),
            AppField(label: 'Notes', controller: _notes, maxLines: null),
            const SizedBox(height: 8),
            SegmentedButton(
              segments: const [
                ButtonSegment(value: CustomerTag.newCustomer, label: Text('New')),
                ButtonSegment(value: CustomerTag.regular, label: Text('Regular')),
              ],
              selected: {_tag},
              onSelectionChanged: (s) => setState(() => _tag = s.single),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _save, child: const Text('Save customer')),
          ]),
        ),
      );
}
