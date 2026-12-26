import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/line_item.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../customers/presentation/customer_form.dart';
import '../domain/order_details.dart';
import '../domain/order_email.dart';
import 'order_form.dart';
import 'order_widgets.dart';
import 'payment_dialog.dart';

class OrderDetailPage extends ConsumerWidget {
  const OrderDetailPage({super.key, required this.orderId});

  final int orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final details = orders.value?.where((o) => o.order.id == orderId).firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order details'),
        actions: [
          if (details != null) ...[
            IconButton(
              tooltip: 'Edit order',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openPage(context, OrderForm(existing: details)),
            ),
            IconButton(
              tooltip: 'Delete order',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ],
      ),
      body: AsyncBody(
        value: orders,
        builder: (_) => details == null
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'Order not found',
                message: 'It may have been deleted.',
              )
            : _Body(details),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final dao = ref.read(databaseProvider).orderDao;
    final sure = await confirmDelete(context, 'this order',
        detail: "Its payments and reminders are deleted too. This can't be undone.");
    if (!sure || !context.mounted) return;
    Navigator.pop(context);
    await dao.remove(orderId);
  }
}

class _Body extends ConsumerWidget {
  const _Body(this.d);

  final OrderDetails d;

  void _notify(BuildContext context) {
    if (d.customer.email != null) {
      openExternal(context, orderEmail(d));
      return;
    }
    showMessage(context, 'Add an email for ${d.customer.name} first.');
    openPage(context, CustomerForm(customer: d.customer));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dao = ref.watch(databaseProvider).orderDao;
    final order = d.order;
    final text = Theme.of(context).textTheme;
    final delivery = order.fulfilment == Fulfilment.delivery;
    final canPay = d.balance > 0 && !d.isCancelled;

    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(d.customer.name, style: text.headlineSmall),
          const SizedBox(height: 4),
          Text('${delivery ? 'Delivery' : 'Pickup'} · ${formatDayTime(order.scheduledAt)}',
              style: text.bodyLarge),
          if (delivery && d.customer.address != null) Text(d.customer.address!),
          if (order.notes != null) ...[
            const SizedBox(height: 12),
            Text(order.notes!, style: text.bodyLarge),
          ],
          if (d.isOpen) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.mail_outline),
              label: const Text('Notify customer'),
              onPressed: () => _notify(context),
            ),
          ],
        ]),
      ),
      const SectionTitle('Status'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Wrap(spacing: 8, runSpacing: 4, children: [
          for (final s in OrderStatus.values)
            ChoiceChip(
              label: Text(statusLabels[s]!),
              selected: order.status == s,
              onSelected: (_) => dao.setStatus(order.id, s),
            ),
        ]),
      ),
      const SectionTitle('Checklist'),
      CheckboxListTile(
        title: const Text('Items prepared'),
        value: order.itemsPrepared,
        onChanged: (v) => dao.setPrepared(order.id, v!),
      ),
      // The two payment ticks follow the recorded payments, so ticking one
      // asks for the amount instead of just setting a flag.
      CheckboxListTile(
        title: const Text('Downpayment received'),
        value: d.paid > 0,
        onChanged: canPay && d.paid == 0
            ? (_) => showPaymentDialog(context, d, PaymentKind.downpayment)
            : null,
      ),
      CheckboxListTile(
        title: Text(delivery ? 'Delivered' : 'Picked up'),
        value: order.handedOver,
        onChanged: (v) => dao.setStatus(
            order.id, v! ? OrderStatus.done : OrderStatus.confirmed),
      ),
      CheckboxListTile(
        title: const Text('Fully paid'),
        value: d.paymentStatus == PaymentStatus.paid,
        onChanged:
            canPay ? (_) => showPaymentDialog(context, d, PaymentKind.balance) : null,
      ),
      const SectionTitle('Items'),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(children: [
          for (final i in d.items)
            AmountRow('${formatQuantity(i.quantity)} ${i.unit} ${i.name}',
                peso(lineTotal(i.quantity, i.unitPrice))),
          if (order.deliveryFee > 0) AmountRow('Delivery fee', peso(order.deliveryFee)),
          const Divider(),
          AmountRow('Total', peso(d.total), bold: true),
          AmountRow('Paid', peso(d.paid)),
          AmountRow('Balance', peso(d.outstanding), bold: true),
          if (d.overpaid > 0) AmountRow('Paid over the total', peso(d.overpaid)),
          const SizedBox(height: 8),
          if (!d.isCancelled)
            Align(
                alignment: Alignment.centerLeft, child: PaymentBadge(d.paymentStatus)),
        ]),
      ),
      SectionTitle(
        'Payments',
        trailing: canPay
            ? TextButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Add payment'),
                onPressed: () => showPaymentDialog(context, d,
                    d.paid == 0 ? PaymentKind.downpayment : PaymentKind.balance),
              )
            : null,
      ),
      if (d.payments.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('No payments recorded yet.'),
        ),
      for (final p in d.payments)
        ListTile(
          title: Text(peso(p.amount)),
          subtitle: Text(
              '${p.kind == PaymentKind.downpayment ? 'Downpayment' : 'Balance'} · ${formatDay(p.paidAt)}'),
          trailing: IconButton(
            tooltip: 'Delete payment of ${peso(p.amount)}',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              if (await confirmDelete(context, 'this ${peso(p.amount)} payment')) {
                await dao.removePayment(p.id);
              }
            },
          ),
        ),
      if (d.reminders.isNotEmpty) ...[
        const SectionTitle('Reminders'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text([
            for (final r in d.reminders)
              reminderChoices[r.minutesBefore] ?? '${r.minutesBefore} minutes before',
          ].join(', ')),
        ),
      ],
    ]);
  }
}
