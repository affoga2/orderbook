import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';
import 'package:orderbook/features/analytics/domain/sales_summary.dart';
import 'package:orderbook/features/analytics/domain/summary_csv.dart';

import 'helpers.dart';

void main() {
  test('spans start on Monday and cross year ends', () {
    final wednesday = DateTime(2026, 12, 30, 15);
    expect(currentSpan(RangeKind.week, wednesday),
        (from: DateTime(2026, 12, 28), until: DateTime(2027, 1, 4)));
    expect(currentSpan(RangeKind.month, wednesday),
        (from: DateTime(2026, 12), until: DateTime(2027)));
    expect(currentSpan(RangeKind.year, wednesday),
        (from: DateTime(2026), until: DateTime(2027)));
  });

  test('sales, expenses, profit, buckets and CSV', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final ana = await addCustomer(db, '=Ana, "Cruz"');
    final ben = await db.customerDao.save(null,
        CustomersCompanion.insert(name: 'Ben', tag: const Value(CustomerTag.regular)));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 12);
    await addOrder(db, ana, today, status: OrderStatus.done, fee: 5000);
    await addOrder(db, ben, today);
    await addOrder(db, ben, today, status: OrderStatus.cancelled);
    await addOrder(db, ben, DateTime(now.year - 2), status: OrderStatus.done);
    final list = await db.purchaseDao.create('Market');
    await db.purchaseDao
        .addItems(list, [(name: 'Flour', quantity: 1, unit: 'kg', unitPrice: 8000)]);
    await db.purchaseDao.updateItem((await db.purchaseDao.getAll()).single.items.single.id,
        const PurchaseItemsCompanion(bought: Value(true)));

    final orders = await db.orderDao.getAll();
    final purchases = await db.purchaseDao.getAll();
    SalesSummary summary(RangeKind kind) => SalesSummary(
        orders: orders, purchases: purchases, span: currentSpan(kind, now));

    final month = summary(RangeKind.month);
    expect((month.sales, month.expenses, month.profit), (35000, 8000, 27000));
    expect((month.orderCount, month.newCustomers, month.regularCustomers), (2, 1, 1));
    expect(month.points.fold(0, (s, p) => s + p.amount), 35000);
    expect(month.topProducts.single, (name: 'Cake', quantity: 2.0, amount: 30000));
    expect(month.outstanding, hasLength(3));

    final year = summary(RangeKind.year);
    expect(year.points, hasLength(12));
    expect(year.points[now.month - 1].amount, 35000);

    final csv = summaryCsv(month);
    expect(csv, contains('Total sales (PHP),350.00'));
    expect(csv, contains('"\'=Ana, ""Cruz"""'));
  });

  testWidgets('dashboard shows totals and opens an unpaid order', (tester) async {
    final now = DateTime.now();
    await pumpApp(tester, seed: (db) async {
      await addOrder(db, await addCustomer(db), DateTime(now.year, now.month, now.day, 9),
          status: OrderStatus.done);
    });
    await tester.tapText('Analytics');
    for (final range in ['Week', 'Year', 'Month']) {
      await tester.tapText(range);
      expect(find.text('₱300.00'), findsWidgets);
    }
    await tester.tapText('Ana Cruz');
    expect(find.text('Order details'), findsOneWidget);
  });
}
