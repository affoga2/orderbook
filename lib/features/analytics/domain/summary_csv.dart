import 'package:intl/intl.dart';

import 'sales_summary.dart';

String summaryCsv(SalesSummary s) {
  final date = DateFormat('yyyy-MM-dd');
  String amount(int centavos) => (centavos / 100).toStringAsFixed(2);
  final rows = <List<Object>>[
    ['From', date.format(s.span.from)],
    ['To', date.format(DateTime(s.span.until.year, s.span.until.month, s.span.until.day - 1))],
    ['Total sales (PHP)', amount(s.sales)],
    ['Total orders', s.orderCount],
    ['Total expenses (PHP)', amount(s.expenses)],
    ['Estimated profit (PHP)', amount(s.profit)],
    ['New customers', s.newCustomers],
    ['Regular customers', s.regularCustomers],
    [],
    [s.byMonth ? 'Month' : 'Day', 'Sales (PHP)'],
    for (final p in s.points)
      [(s.byMonth ? DateFormat('yyyy-MM') : date).format(p.start), amount(p.amount)],
    [],
    ['Top products', 'Quantity', 'Sales (PHP)'],
    for (final p in s.topProducts) [p.name, p.quantity, amount(p.amount)],
    [],
    ['Outstanding: customer', 'Order date', 'Total (PHP)', 'Paid (PHP)', 'Balance (PHP)'],
    for (final o in s.outstanding)
      [
        o.customer.name,
        date.format(o.order.scheduledAt),
        amount(o.total),
        amount(o.paid),
        amount(o.outstanding),
      ],
  ];
  return rows.map((r) => r.map(_cell).join(',')).join('\r\n');
}

String _cell(Object value) {
  var text = '$value';
  // Typed-in names starting like a formula would run when opened in Excel.
  if (value is String && RegExp(r'^[=+@\t\r]|^-(?!\d)').hasMatch(text)) text = "'$text";
  return text.contains(RegExp('[",\r\n]')) ? '"${text.replaceAll('"', '""')}"' : text;
}
