import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/files.dart';
import '../../../core/format.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../costing/domain/purchase_details.dart';
import '../../schedule/presentation/order_detail_page.dart';
import '../../schedule/presentation/order_widgets.dart';
import '../../settings/presentation/settings_page.dart';
import '../domain/sales_summary.dart';
import '../domain/summary_csv.dart';
import 'charts.dart';

class AnalyticsPage extends ConsumerStatefulWidget {
  const AnalyticsPage({super.key});

  @override
  ConsumerState<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends ConsumerState<AnalyticsPage> {
  RangeKind _kind = RangeKind.month;
  DateSpan? _custom;

  Future<void> _pickRange(RangeKind kind) async {
    if (kind == RangeKind.custom) {
      final now = DateTime.now();
      final picked = await showDateRangePicker(
        context: context,
        firstDate: DateTime(2020),
        lastDate: DateTime(now.year + 5, 12, 31),
        initialDateRange: DateTimeRange(start: DateTime(now.year, now.month), end: now),
      );
      if (picked == null) return;
      final end = picked.end;
      _custom = (
        from: dayOf(picked.start),
        until: DateTime(end.year, end.month, end.day + 1),
      );
    }
    if (mounted) setState(() => _kind = kind);
  }

  Future<void> _export(SalesSummary summary) async {
    try {
      final name = 'sales-${DateFormat('yyyy-MM-dd').format(summary.span.from)}.csv';
      // The leading mark makes Excel read ñ and other letters correctly.
      final saved = await saveTextFile(name, '\uFEFF${summaryCsv(summary)}', 'text/csv');
      if (saved && mounted) showMessage(context, 'Summary saved');
    } catch (e) {
      if (mounted) showMessage(context, "Couldn't save the file: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final orders = ref.watch(ordersProvider);
    final purchases =
        ref.watch(purchaseListsProvider).value ?? const <PurchaseDetails>[];
    final span = _kind == RangeKind.custom
        ? _custom!
        : currentSpan(_kind, DateTime.now());
    final summary = orders.hasValue
        ? SalesSummary(orders: orders.requireValue, purchases: purchases, span: span)
        : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics'), actions: [
        IconButton(
          tooltip: 'Export as CSV',
          icon: const Icon(Icons.file_download_outlined),
          onPressed: summary == null ? null : () => _export(summary),
        ),
        const SettingsButton(),
      ]),
      body: AsyncBody(
        value: orders,
        builder: (all) => all.isEmpty && purchases.isEmpty
            ? const EmptyState(
                icon: Icons.insights_outlined,
                title: 'Nothing to show yet',
                message: 'Your sales, expenses and best sellers appear here once you add orders.',
              )
            : _content(summary!),
      ),
    );
  }

  Widget _content(SalesSummary s) {
    final lastDay =
        DateTime(s.span.until.year, s.span.until.month, s.span.until.day - 1);
    final colors = Theme.of(context).colorScheme;
    const inset = EdgeInsets.symmetric(horizontal: 16);
    return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
      Padding(
        padding: inset,
        child: Wrap(spacing: 8, children: [
          for (final k in RangeKind.values)
            ChoiceChip(
              label: Text(k.label),
              showCheckmark: false,
              selected: _kind == k,
              onSelected: (_) => _pickRange(k),
            ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Text(
            '${DateFormat('MMM d').format(s.span.from)} – ${DateFormat('MMM d, y').format(lastDay)}'),
      ),
      Padding(
        padding: inset,
        child: Column(spacing: 12, children: [
          _TileRow(
            _Tile('Total sales', peso(s.sales), 'Completed orders'),
            _Tile('Total orders', '${s.orderCount}', 'Without cancelled'),
          ),
          _TileRow(
            _Tile('Total expenses', peso(s.expenses), 'Items bought in Costing'),
            _Tile('Estimated profit', peso(s.profit), 'Sales minus expenses',
                color: s.profit < 0 ? colors.error : null),
          ),
        ]),
      ),
      SectionTitle(s.byMonth ? 'Sales by month' : 'Sales by day'),
      Padding(
        padding: inset,
        child: s.sales == 0
            ? const Text('No completed orders in these dates. '
                'Mark an order Done and it counts as a sale.')
            : SalesChart(s),
      ),
      const SectionTitle('Top products'),
      Padding(
        padding: inset,
        child: s.topProducts.isEmpty
            ? const Text('Your best sellers in these dates appear here.')
            : TopProductsChart(s.topProducts),
      ),
      const SectionTitle('New and regular customers'),
      Padding(
        padding: inset,
        child: s.newCustomers + s.regularCustomers == 0
            ? const Text('No customers ordered in these dates.')
            : CustomerSplitChart(
                newCustomers: s.newCustomers, regularCustomers: s.regularCustomers),
      ),
      const SectionTitle('Outstanding balances (all dates)'),
      if (s.outstanding.isEmpty)
        const Padding(padding: inset, child: Text('Everyone has paid in full.'))
      else ...[
        Padding(
          padding: inset,
          child: AmountRow('Total owed to you', peso(s.outstandingTotal), bold: true),
        ),
        for (final o in s.outstanding)
          ListTile(
            title: Text(o.customer.name),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(formatDay(o.order.scheduledAt)),
                  PaymentBadge(o.paymentStatus),
                ],
              ),
            ),
            trailing:
                Text(peso(o.outstanding), style: Theme.of(context).textTheme.titleSmall),
            onTap: () => openPage(context, OrderDetailPage(orderId: o.order.id)),
          ),
      ],
    ]);
  }
}

class _TileRow extends StatelessWidget {
  const _TileRow(this.left, this.right);

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [Expanded(child: left), Expanded(child: right)],
        ),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(this.label, this.value, this.note, {this.color});

  final String label;
  final String value;
  final String note;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: text.titleSmall),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: text.titleLarge?.copyWith(color: color)),
          ),
          Text(note, style: text.bodySmall),
        ]),
      ),
    );
  }
}
