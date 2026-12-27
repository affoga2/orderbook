import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';
import 'package:orderbook/features/schedule/domain/order_details.dart';
import 'package:table_calendar/table_calendar.dart';

import 'helpers.dart';

void main() {
  testWidgets('book an order for a new customer with a custom item', (tester) async {
    final (db, reminders) = await pumpApp(tester);
    expect(find.textContaining('No orders yet'), findsOneWidget);

    await tester.tapText('New order');
    await tester.tapText('Save order');
    expect(find.text('An order needs a customer'), findsOneWidget);
    expect(find.text('Add at least one item'), findsOneWidget);

    await tester.tapText('Choose a customer');
    await tester.tapText('Add new customer');
    await tester.fill('Name', 'Ben Reyes');
    await tester.tapText('Save customer');
    expect(find.text('Ben Reyes'), findsOneWidget);

    await tester.tapText('Delivery');
    await tester.fill('Delivery fee', '50');
    await tester.tapText('Custom item');
    await tester.fill('Name', 'Ube cake');
    await tester.fill('Quantity', '2');
    await tester.fill('Price per unit', '450');
    expect(find.text('Subtotal: ₱900.00'), findsOneWidget);
    await tester.tapText('Save');
    expect(find.text('Total ₱950.00'), findsOneWidget);
    await tester.tapText('Save order');

    final saved = (await db.orderDao.getAll()).single;
    expect(saved.total, 95000);
    expect(saved.order.status, OrderStatus.pending);
    expect(reminders.lastSync.single.order.id, saved.order.id);
  });

  testWidgets('open a booking, take payments and hand it over', (tester) async {
    final now = DateTime.now();
    final (db, _) = await pumpApp(tester, seed: (db) async {
      await addOrder(
          db, await addCustomer(db), DateTime(now.year, now.month, now.day, 23, 59));
    });
    expect(find.textContaining('1 order today'), findsOneWidget);
    await tester.tapOn(find.textContaining('Ana Cruz'));

    await tester.tapText('Downpayment received');
    await tester.fill('Amount', '999');
    await tester.tapText('Save payment');
    expect(find.text("Can't be more than ₱300.00"), findsOneWidget);
    await tester.fill('Amount', '100');
    await tester.tapText('Save payment');

    await tester.tapText('Fully paid');
    await tester.tapText('Save payment');
    await tester.tapText('Picked up');
    final o = (await db.orderDao.getAll()).single;
    expect((o.paid, o.balance, o.order.status), (30000, 0, OrderStatus.done));
  });

  testWidgets('the week strip opens to a month, and upcoming jumps to its day',
      (tester) async {
    final now = DateTime.now();
    await pumpApp(tester, seed: (db) async {
      await addOrder(
          db, await addCustomer(db), DateTime(now.year, now.month, now.day + 40, 9));
    });
    double height() => tester.getSize(find.byType(TableCalendar<OrderDetails>)).height;
    final week = height();
    await tester.tapText('Month');
    expect(height(), greaterThan(week));
    await tester.tapText('Week');
    expect(height(), week);

    expect(find.text('Ana Cruz'), findsNothing);
    await tester.tapOn(find.textContaining('1 upcoming'));
    expect(find.text('Ana Cruz'), findsOneWidget);
    expect(find.text('Unpaid'), findsOneWidget);
  });

  testWidgets('the calendar shows how many orders a day has', (tester) async {
    final now = DateTime.now();
    await pumpApp(tester, seed: (db) async {
      final ana = await addCustomer(db);
      for (final status in [
        OrderStatus.pending,
        OrderStatus.confirmed,
        OrderStatus.done,
        OrderStatus.cancelled,
      ]) {
        await addOrder(db, ana, now, status: status);
      }
    });
    expect(find.descendant(of: find.byType(Badge), matching: find.text('3')), findsOneWidget);
  });

  testWidgets('deleting an order asks first', (tester) async {
    final now = DateTime.now();
    final (db, _) = await pumpApp(tester, seed: (db) async {
      await addOrder(db, await addCustomer(db), now);
    });
    await tester.tapOn(find.textContaining('Ana Cruz'));
    await tester.tapOn(find.byTooltip('Delete order'));
    await tester.tapText('Keep');
    expect(await db.orderDao.getAll(), hasLength(1));
    await tester.tapOn(find.byTooltip('Delete order'));
    await tester.tapText('Delete');
    expect(await db.orderDao.getAll(), isEmpty);
    expect(find.textContaining('No orders yet'), findsOneWidget);
  });
}
