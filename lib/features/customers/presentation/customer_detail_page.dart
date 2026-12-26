import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../schedule/domain/order_details.dart';
import '../../schedule/presentation/order_form.dart';
import '../../schedule/presentation/order_widgets.dart';
import '../../settings/data/settings.dart';
import '../domain/customer_summary.dart';
import 'customer_form.dart';
import 'customers_page.dart';

class CustomerDetailPage extends ConsumerWidget {
  const CustomerDetailPage({super.key, required this.customerId});

  final int customerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customers = ref.watch(customersProvider);
    final customer = customers.value?.where((c) => c.id == customerId).firstOrNull;
    final orders = ref.watch(ordersProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer'),
        actions: [
          if (customer != null) ...[
            IconButton(
              tooltip: 'Edit customer',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => openPage(context, CustomerForm(customer: customer)),
            ),
            IconButton(
              tooltip: 'Delete customer',
              icon: const Icon(Icons.delete_outline),
              onPressed: orders.hasValue
                  ? () => _delete(context, ref, customer, orders.requireValue)
                  : null,
            ),
          ],
        ],
      ),
      body: AsyncBody(
        value: orders,
        builder: (all) => customer == null
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'Customer not found',
                message: 'They may have been deleted.',
              )
            : _Body(CustomerSummary(customer, all)),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, Customer customer,
      List<OrderDetails> orders) async {
    if (orders.any((o) => o.customer.id == customerId)) {
      showMessage(context,
          "${customer.name} still has orders. Delete those first, so your sales stay correct.");
      return;
    }
    final dao = ref.read(databaseProvider).customerDao;
    if (!await confirmDelete(context, customer.name) || !context.mounted) return;
    Navigator.pop(context);
    await dao.remove(customerId);
  }
}

class _Body extends ConsumerWidget {
  const _Body(this.s);

  final CustomerSummary s;

  Future<void> _launch(BuildContext context, String scheme) => openExternal(context,
      Uri(scheme: scheme, path: s.customer.phone!.replaceAll(RegExp(r'[^\d+]'), '')));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = s.customer;
    final text = Theme.of(context).textTheme;
    final hasPhone = c.phone != null;
    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text(c.name, style: text.headlineSmall)),
            CustomerTagBadge(c.tag),
          ]),
          for (final line in [c.phone, c.email, c.address, c.notes])
            if (line != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(line, style: text.bodyLarge),
              ),
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: [
            FilledButton.icon(
              icon: const Icon(Icons.add),
              label: const Text('New order'),
              onPressed: () => openPage(context, OrderForm(customer: c)),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.call_outlined),
              label: const Text('Call'),
              onPressed: hasPhone ? () => _launch(context, 'tel') : null,
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.sms_outlined),
              label: const Text('Message'),
              onPressed: hasPhone ? () => _launch(context, 'sms') : null,
            ),
          ]),
          const SizedBox(height: 16),
          AmountRow('Total spent', peso(s.totalSpent), bold: true),
          AmountRow('Outstanding balance', peso(s.outstanding), bold: true),
        ]),
      ),
      if (s.suggestRegular(ref.watch(settingsProvider).regularAfter))
        Card.filled(
          margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: ListTile(
            title: Text('${s.orderCount} orders so far'),
            subtitle: const Text('Tag them as a regular?'),
            trailing: FilledButton(
              onPressed: () => ref.read(databaseProvider).customerDao.save(
                  c.id, const CustomersCompanion(tag: Value(CustomerTag.regular))),
              child: const Text('Make regular'),
            ),
          ),
        ),
      const SectionTitle('Order history'),
      if (s.orders.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Text('No orders yet. Tap "New order" to add the first one.'),
        ),
      for (final o in s.orders) OrderRow(o, inHistory: true),
    ]);
  }
}
