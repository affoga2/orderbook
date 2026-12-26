import '../../../core/database/database.dart';
import '../../../core/line_item.dart';
import '../../costing/domain/purchase_details.dart';
import '../../schedule/domain/order_details.dart';

enum RangeKind {
  week('Week'),
  month('Month'),
  year('Year'),
  custom('Custom');

  const RangeKind(this.label);
  final String label;
}

/// Whole days from [from] up to but not including [until].
typedef DateSpan = ({DateTime from, DateTime until});

/// The week (from Monday), month or year around [now].
DateSpan currentSpan(RangeKind kind, DateTime now) => switch (kind) {
      RangeKind.week => (
          from: DateTime(now.year, now.month, now.day - now.weekday + 1),
          until: DateTime(now.year, now.month, now.day - now.weekday + 8),
        ),
      RangeKind.year => (from: DateTime(now.year), until: DateTime(now.year + 1)),
      _ => (
          from: DateTime(now.year, now.month),
          until: DateTime(now.year, now.month + 1),
        ),
    };

typedef SalesPoint = ({DateTime start, int amount});
typedef ProductSales = ({String name, double quantity, int amount});

class SalesSummary {
  SalesSummary({
    required List<OrderDetails> orders,
    required List<PurchaseDetails> purchases,
    required this.span,
  }) {
    bool inSpan(DateTime d) => !d.isBefore(span.from) && d.isBefore(span.until);
    final active =
        orders.where((o) => !o.isCancelled && inSpan(o.order.scheduledAt)).toList();
    final done = active.where((o) => o.order.status == OrderStatus.done).toList();

    orderCount = active.length;
    sales = done.fold(0, (sum, o) => sum + o.total);
    expenses = purchases
        .where((p) => inSpan(p.list.createdAt))
        .fold(0, (sum, p) => sum + p.actualTotal);

    final customers = {for (final o in active) o.customer.id: o.customer.tag};
    regularCustomers = customers.values.where((t) => t == CustomerTag.regular).length;
    newCustomers = customers.length - regularCustomers;

    points = _points(done);
    topProducts = _topProducts(done);
    outstanding = orders.where((o) => o.outstanding > 0).toList();
  }

  final DateSpan span;

  /// All orders in the range except cancelled ones.
  late final int orderCount;

  /// Totals of completed orders only.
  late final int sales;
  late final int expenses;
  late final int newCustomers;
  late final int regularCustomers;
  late final List<SalesPoint> points;
  late final List<ProductSales> topProducts;

  /// Every unpaid or part-paid order, whatever its date.
  late final List<OrderDetails> outstanding;

  int get profit => sales - expenses;
  int get outstandingTotal => outstanding.fold(0, (sum, o) => sum + o.outstanding);

  /// Longer ranges are added up per month so the bars stay readable.
  bool get byMonth => span.until.difference(span.from).inDays > 31;

  List<SalesPoint> _points(List<OrderDetails> done) {
    DateTime bucket(DateTime d) =>
        byMonth ? DateTime(d.year, d.month) : DateTime(d.year, d.month, d.day);
    final amounts = <DateTime, int>{};
    for (final o in done) {
      final key = bucket(o.order.scheduledAt);
      amounts[key] = (amounts[key] ?? 0) + o.total;
    }
    final result = <SalesPoint>[];
    var start = bucket(span.from);
    while (start.isBefore(span.until)) {
      result.add((start: start, amount: amounts[start] ?? 0));
      start = byMonth
          ? DateTime(start.year, start.month + 1)
          : DateTime(start.year, start.month, start.day + 1);
    }
    return result;
  }

  static List<ProductSales> _topProducts(List<OrderDetails> done) {
    final byName = <String, ProductSales>{};
    for (final item in done.expand((o) => o.items)) {
      final key = item.name.toLowerCase();
      final old = byName[key];
      byName[key] = (
        name: old?.name ?? item.name,
        quantity: (old?.quantity ?? 0) + item.quantity,
        amount: (old?.amount ?? 0) + lineTotal(item.quantity, item.unitPrice),
      );
    }
    final sorted = byName.values.toList()..sort((a, b) => b.amount.compareTo(a.amount));
    return sorted.take(5).toList();
  }
}
