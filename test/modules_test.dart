import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';

import 'helpers.dart';

void main() {
  testWidgets('prices: add, filter, edit, use in an order, delete', (tester) async {
    final (db, _) = await pumpApp(tester, seed: (db) async {
      await addCustomer(db);
      await db.productDao.save(
          null,
          ProductsCompanion.insert(
              name: 'Pancit', category: 'Food', unit: 'tray', price: 65000));
    });
    await tester.tapText('Prices');
    await tester.tapText('New product');
    await tester.tapText('Save product');
    expect(find.text('Enter name'), findsOneWidget);
    await tester.fill('Name', 'Ube cake');
    await tester.fill('Category', 'Cakes');
    await tester.fill('Selling price', '450');
    await tester.tapText('Save product');

    await tester.tapOn(find.widgetWithText(ChoiceChip, 'Cakes'));
    expect(find.text('Ube cake'), findsOneWidget);
    expect(find.text('Pancit'), findsNothing);

    await tester.tapText('Ube cake');
    await tester.fill('Selling price', '500');
    await tester.tapText('Save product');
    expect(find.text('₱500.00 / pc'), findsOneWidget);

    await tester.tapText('Schedule');
    await tester.tapText('New order');
    await tester.tapText('Choose a customer');
    await tester.tapText('Ana Cruz');
    await tester.tapText('From prices');
    await tester.tapText('Ube cake');
    await tester.tapText('Save');
    await tester.tapText('Save order');
    expect((await db.orderDao.getAll()).single.total, 50000);

    await tester.tapText('Prices');
    await tester.tapText('Ube cake');
    await tester.tapOn(find.byTooltip('Delete product'));
    await tester.tapText('Delete');
    final item = (await db.orderDao.getAll()).single.items.single;
    expect((item.name, item.productId), ('Ube cake', null));
  });

  testWidgets('recipes: add, tick ingredients, reset, send to a purchase list',
      (tester) async {
    final (db, _) = await pumpApp(tester);
    await tester.tapText('Recipes');
    expect(find.text('No recipes yet'), findsOneWidget);
    await tester.tapText('New recipe');
    await tester.fill('Name', 'Leche flan');
    await tester.fill('Servings', '4');
    await tester.tapText('Add ingredient');
    await tester.fill('Name', 'Egg');
    await tester.fill('Quantity', '10');
    await tester.fill('Price per unit', '8');
    await tester.tapText('Save');
    await tester.fill('Steps', 'Mix\nSteam');
    await tester.tapText('Save recipe');

    await tester.tapText('Leche flan');
    expect(find.text('₱20.00'), findsOneWidget);
    await tester.tapText('10 pc Egg');
    expect(find.text('Ingredients (1 of 1 ready)'), findsOneWidget);
    await tester.tapText('Reset checklist');
    expect(find.text('Ingredients (0 of 1 ready)'), findsOneWidget);
    expect(find.text('2.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tapText('Costing');
    await tester.tapText('New list');
    await tester.tapText('Save');
    await tester.tapText('From recipe');
    await tester.tapText('Leche flan');
    await tester.tapOn(find.byType(Checkbox));
    await tester.tapText('Paid ₱80.00');
    await tester.fill('Total paid', '95');
    await tester.tapText('Save');
    expect(find.text('Over estimate so far'), findsOneWidget);
    expect(find.text('₱15.00'), findsOneWidget);
    expect((await db.purchaseDao.getAll()).single.actualTotal, 9500);

    await tester.tapOn(find.byTooltip('List options'));
    await tester.tapText('Duplicate');
    expect(find.text('Market list (copy)'), findsOneWidget);
  });

  testWidgets('customers: filter, suggest regular, history, guarded delete',
      (tester) async {
    final (db, _) = await pumpApp(tester, seed: (db) async {
      final ana = await addCustomer(db);
      for (var i = 0; i < 3; i++) {
        await addOrder(db, ana, DateTime(2030, 1, i + 1));
      }
      await db.customerDao.save(
          null,
          CustomersCompanion.insert(
              name: 'Ben Reyes', tag: const Value(CustomerTag.regular)));
    });
    await tester.tapText('Customers');
    await tester.tapOn(find.widgetWithText(ChoiceChip, 'New'));
    expect(find.text('Ben Reyes'), findsNothing);
    expect(find.text('3 orders · owes ₱900.00'), findsOneWidget);

    await tester.tapText('Ana Cruz');
    await tester.tapText('Make regular');
    expect(find.text('Make regular'), findsNothing);
    final ana = (await db.select(db.customers).get()).first;
    expect(ana.tag, CustomerTag.regular);

    await tester.tapOn(find.byTooltip('Delete customer'));
    expect(find.textContaining('still has orders'), findsOneWidget);
    expect(await db.select(db.customers).get(), hasLength(2));
  });
}
