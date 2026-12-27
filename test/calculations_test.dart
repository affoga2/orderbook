import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';
import 'package:orderbook/core/format.dart';
import 'package:orderbook/core/line_item.dart';
import 'package:orderbook/features/costing/domain/purchase_details.dart';
import 'package:orderbook/features/customers/domain/customer_summary.dart';
import 'package:orderbook/features/schedule/domain/order_details.dart';

import 'helpers.dart';

void main() {
  test('peso amounts are read and shown exactly', () {
    expect(parsePeso('1,250.50'), 125050);
    expect(parsePeso('₱19.99'), 1999);
    expect(parsePeso('0'), 0);
    for (final bad in ['', '-5', '1.234', 'abc', '1.2.3']) {
      expect(parsePeso(bad), isNull, reason: bad);
    }
    expect(peso(125050), '₱1,250.50');
    expect(pesoInput(125050), '1250.50');
    expect(pesoInput(15000), '150');
  });

  test('quantities must be above zero', () {
    expect(parseQuantity('1.5'), 1.5);
    expect(parseQuantity('.25'), 0.25);
    for (final bad in ['0', '-1', '', 'x']) {
      expect(parseQuantity(bad), isNull, reason: bad);
    }
    expect(formatQuantity(2), '2');
    expect(formatQuantity(0.5), '0.5');
  });

  test('line totals round to the nearest centavo', () {
    expect(lineTotal(1.5, 9999), 14999);
    expect(lineTotal(3, 1010), 3030);
  });

  group('orders', () {
    late AppDatabase db;
    setUp(() => db = memoryDatabase());
    tearDown(() => db.close());

    Future<OrderDetails> first() async => (await db.orderDao.getAll()).first;

    test('total, balance and badge follow the payments', () async {
      final id = await addOrder(db, await addCustomer(db), DateTime(2030), fee: 5000);
      var o = await first();
      expect((o.itemsTotal, o.total, o.balance), (30000, 35000, 35000));
      expect(o.paymentStatus, PaymentStatus.unpaid);

      await db.orderDao.addPayment(id, PaymentKind.downpayment, 10000);
      o = await first();
      expect((o.downpayment, o.balance), (10000, 25000));
      expect(o.paymentStatus, PaymentStatus.downpayment);

      await db.orderDao.addPayment(id, PaymentKind.balance, 25000);
      o = await first();
      expect((o.balance, o.paymentStatus), (0, PaymentStatus.paid));
    });

    test('a cancelled order owes nothing', () async {
      await addOrder(db, await addCustomer(db), DateTime(2030),
          status: OrderStatus.cancelled);
      expect((await first()).outstanding, 0);
    });

    test('editing replaces items and reminders but keeps payments', () async {
      final id = await addOrder(db, await addCustomer(db), DateTime(2030),
          reminders: {60, 180});
      await db.orderDao.addPayment(id, PaymentKind.downpayment, 5000);
      await db.orderDao.save(
        id: id,
        order: const OrdersCompanion(),
        items: const [],
        reminderMinutes: {1440},
      );
      final o = await first();
      expect(o.items, isEmpty);
      expect(o.reminders.map((r) => r.minutesBefore), [1440]);
      expect(o.paid, 5000);
    });

    test('deleting an order removes everything that belongs to it', () async {
      final id = await addOrder(db, await addCustomer(db), DateTime(2030), reminders: {60});
      await db.orderDao.addPayment(id, PaymentKind.downpayment, 5000);
      await db.orderDao.remove(id);
      for (final rows in [
        await db.select(db.orderItems).get(),
        await db.select(db.payments).get(),
        await db.select(db.reminders).get(),
      ]) {
        expect(rows, isEmpty);
      }
    });

    test('a customer with orders cannot be deleted', () async {
      final ana = await addCustomer(db);
      await addOrder(db, ana, DateTime(2030));
      await expectLater(db.customerDao.remove(ana.id), throwsA(anything));
    });

    test('open orders get their future reminders and a due alarm, soonest first', () async {
      final ana = await addCustomer(db);
      final due = DateTime(2030, 1, 10, 15);
      final open = await addOrder(db, ana, due, reminders: {60, 180, 1440});
      await addOrder(db, ana, due, status: OrderStatus.done, reminders: {60});
      await addOrder(db, ana, due, status: OrderStatus.cancelled, reminders: {60});
      final planned = plannedReminders(await db.orderDao.getAll(),
          DateTime(2030, 1, 10), formatDayTime);
      expect(planned.map((r) => (r.orderId, r.at, r.isDue)), [
        (open, DateTime(2030, 1, 10, 12), false),
        (open, DateTime(2030, 1, 10, 14), false),
        (open, due, true),
      ]);
      expect(planned.map((r) => r.id).toSet(), hasLength(3));
      expect(planned.last.title, 'Pickup due now for Ana Cruz');
      expect(planned.first.title, 'Pickup for Ana Cruz');
    });
  });

  test('recipe cost and cost per serving', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await db.recipeDao.save(null, RecipesCompanion.insert(name: 'Leche flan', servings: 3), const [
      RecipeIngredientsCompanion(
          name: Value('Egg'), quantity: Value(10), unit: Value('pc'), unitPrice: Value(850)),
      RecipeIngredientsCompanion(
          name: Value('Milk'), quantity: Value(1.5), unit: Value('can'), unitPrice: Value(4333)),
    ]);
    final r = (await db.recipeDao.getAll()).single;
    expect(r.totalCost, 8500 + 6500);
    expect(r.costPerServing, 5000);
  });

  test('purchase totals compare the estimate with what was paid', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final id = await db.purchaseDao.create('Market list');
    await db.purchaseDao.addItems(id, const [
      (name: 'Flour', quantity: 2, unit: 'kg', unitPrice: 6000),
      (name: 'Sugar', quantity: 1, unit: 'kg', unitPrice: 9000),
      (name: 'Eggs', quantity: 1, unit: 'tray', unitPrice: 25000),
    ]);
    Future<PurchaseDetails> latest() async => (await db.purchaseDao.getAll()).first;
    var l = await latest();
    expect((l.estimatedTotal, l.actualTotal, l.overBudget), (46000, 0, 0));

    // Flour cost more; sugar was bought at the estimate; eggs weren't bought.
    await db.purchaseDao.updateItem(l.items[0].id,
        const PurchaseItemsCompanion(bought: Value(true), actualPaid: Value(13000)));
    await db.purchaseDao
        .updateItem(l.items[1].id, const PurchaseItemsCompanion(bought: Value(true)));
    l = await latest();
    expect((l.actualTotal, l.overBudget, l.boughtCount), (22000, 1000, 2));

    await db.purchaseDao.duplicate(l);
    final copy = await latest();
    expect((copy.list.name, copy.estimatedTotal, copy.boughtCount),
        ('Market list (copy)', 46000, 0));
  });

  test('customer totals leave out cancelled orders', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final ana = await addCustomer(db);
    final id = await addOrder(db, ana, DateTime(2030));
    await db.orderDao.addPayment(id, PaymentKind.downpayment, 10000);
    await addOrder(db, ana, DateTime(2030));
    await addOrder(db, ana, DateTime(2030), status: OrderStatus.cancelled);
    final s = CustomerSummary(ana, await db.orderDao.getAll());
    expect((s.orderCount, s.totalSpent, s.outstanding), (2, 10000, 50000));
    expect(s.suggestRegular(2), isTrue);
    expect(s.suggestRegular(3), isFalse);
  });
}
