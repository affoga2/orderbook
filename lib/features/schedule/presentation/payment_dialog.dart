import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/widgets/fields.dart';
import '../domain/order_details.dart';

Future<void> showPaymentDialog(BuildContext context, OrderDetails order, PaymentKind kind) =>
    showDialog(context: context, builder: (_) => _PaymentDialog(order, kind));

class _PaymentDialog extends ConsumerStatefulWidget {
  const _PaymentDialog(this.order, this.kind);

  final OrderDetails order;
  final PaymentKind kind;

  @override
  ConsumerState<_PaymentDialog> createState() => _PaymentDialogState();
}

class _PaymentDialogState extends ConsumerState<_PaymentDialog> {
  final _form = GlobalKey<FormState>();
  late PaymentKind _kind = widget.kind;
  late final _amount = TextEditingController(
      text: widget.kind == PaymentKind.balance ? pesoInput(widget.order.balance) : '');

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    await ref
        .read(databaseProvider)
        .orderDao
        .addPayment(widget.order.order.id, _kind, parsePeso(_amount.text)!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        scrollable: true,
        title: const Text('Add payment'),
        content: Form(
          key: _form,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SegmentedButton(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: PaymentKind.downpayment, label: Text('Downpayment')),
                ButtonSegment(value: PaymentKind.balance, label: Text('Balance')),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() {
                _kind = s.single;
                if (_kind == PaymentKind.balance) {
                  _amount.text = pesoInput(widget.order.balance);
                }
              }),
            ),
            const SizedBox(height: 8),
            PesoField(
              label: 'Amount',
              controller: _amount,
              autofocus: true,
              max: widget.order.balance,
              helper: 'Balance is ${peso(widget.order.balance)}',
            ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save payment')),
        ],
      );
}
