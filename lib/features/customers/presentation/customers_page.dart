import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../schedule/domain/order_details.dart';
import '../../settings/presentation/settings_page.dart';
import '../domain/customer_summary.dart';
import 'customer_detail_page.dart';
import 'customer_form.dart';

class CustomersPage extends ConsumerStatefulWidget {
  const CustomersPage({super.key});

  @override
  ConsumerState<CustomersPage> createState() => _CustomersPageState();
}

class _CustomersPageState extends ConsumerState<CustomersPage> {
  String _search = '';
  CustomerTag? _tag;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Customers'), actions: const [SettingsButton()]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('New customer'),
          onPressed: () => openPage(context, const CustomerForm()),
        ),
        body: AsyncBody(value: ref.watch(customersProvider), builder: _content),
      );

  Widget _content(List<Customer> customers) {
    if (customers.isEmpty) {
      return const EmptyState(
        icon: Icons.people_outline,
        title: 'No customers yet',
        message: 'Add a customer here, or while taking their first order.',
      );
    }
    final orders = ref.watch(ordersProvider).value ?? const <OrderDetails>[];
    final shown = customers
        .where((c) =>
            (_tag == null || c.tag == _tag) &&
            (c.name.toLowerCase().contains(_search) ||
                (c.phone ?? '').contains(_search)))
        .toList();
    return Column(children: [
      SearchField(
        hint: 'Search name or phone',
        onChanged: (s) => setState(() => _search = s.trim().toLowerCase()),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(spacing: 8, children: [
          for (final (tag, label) in const [
            (null, 'All'),
            (CustomerTag.newCustomer, 'New'),
            (CustomerTag.regular, 'Regular'),
          ])
            ChoiceChip(
              label: Text(label),
              selected: _tag == tag,
              onSelected: (_) => setState(() => _tag = tag),
            ),
        ]),
      ),
      Expanded(
        child: shown.isEmpty
            ? const EmptyState(
                icon: Icons.search_off,
                title: 'No matches',
                message: 'Try another name or tag.',
              )
            : ListView.builder(
                padding: const EdgeInsets.only(bottom: 96),
                itemCount: shown.length,
                itemBuilder: (context, i) {
                  final s = CustomerSummary(shown[i], orders);
                  return ListTile(
                    title: Text(s.customer.name),
                    subtitle: Text([
                      s.orderCount == 1 ? '1 order' : '${s.orderCount} orders',
                      if (s.outstanding > 0) 'owes ${peso(s.outstanding)}',
                    ].join(' · ')),
                    trailing: CustomerTagBadge(s.customer.tag),
                    onTap: () => openPage(
                        context, CustomerDetailPage(customerId: s.customer.id)),
                  );
                },
              ),
      ),
    ]);
  }
}

class CustomerTagBadge extends StatelessWidget {
  const CustomerTagBadge(this.tag, {super.key});

  final CustomerTag tag;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return tag == CustomerTag.regular
        ? StatusBadge('Regular', color: c.primaryContainer, onColor: c.onPrimaryContainer)
        : StatusBadge('New', color: c.surfaceContainerHighest, onColor: c.onSurface);
  }
}
