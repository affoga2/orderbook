import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';
import 'package:orderbook/features/schedule/domain/order_email.dart';
import 'package:orderbook/features/settings/data/backup.dart';

import 'helpers.dart';

void main() {
  test('updating the app keeps customers saved before emails existed', () async {
    final db = AppDatabase(NativeDatabase.memory(setup: (raw) {
      raw.execute('CREATE TABLE customers (id INTEGER PRIMARY KEY AUTOINCREMENT, '
          'name TEXT NOT NULL, phone TEXT, address TEXT, notes TEXT, '
          "tag TEXT NOT NULL DEFAULT 'newCustomer', created_at INTEGER NOT NULL DEFAULT 0)");
      raw.execute("INSERT INTO customers (name, phone) VALUES ('Ana Cruz', '09171234567')");
      raw.execute('PRAGMA user_version = 1');
    }));
    addTearDown(db.close);
    final ana = (await db.select(db.customers).get()).single;
    expect((ana.name, ana.phone, ana.email), ('Ana Cruz', '09171234567', null));
  });

  test('a backup made before emails existed still restores', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    await addCustomer(db);
    final old = jsonDecode(await exportBackup(db, Directory.systemTemp)) as Map;
    final customers = (old['tables'] as Map)['customers'] as List;
    (customers.single as Map).remove('email');
    await restoreBackup(db, Directory.systemTemp, jsonEncode(old));
    expect((await db.select(db.customers).get()).single.email, isNull);
  });

  test('the email says pickup or delivery, and what is left to pay', () async {
    final db = memoryDatabase();
    addTearDown(db.close);
    final ana = await db.customerDao.save(null,
        CustomersCompanion.insert(name: 'Ana & Co', email: const Value('a+b@example.com')));
    final pickup = await addOrder(db, ana, DateTime(2030));
    await db.orderDao.addPayment(pickup, PaymentKind.balance, 30000);
    await addOrder(db, ana, DateTime(2031), fee: 5000);
    final [ready, onItsWay] = (await db.orderDao.getAll()).map(orderEmail).toList();

    expect(Uri.decodeComponent(ready.path), 'a+b@example.com');
    expect(ready.query, isNot(contains('+')));
    expect(ready.queryParameters['subject'], 'Your order is ready for pickup');
    expect(ready.queryParameters['body'], contains('Hi Ana & Co,'));
    expect(ready.queryParameters['body'], contains('- 2 pc Cake'));
    expect(ready.queryParameters['body'], isNot(contains('Balance')));
    expect(onItsWay.queryParameters['subject'], 'Your order is out for delivery');
    expect(onItsWay.queryParameters['body'], contains('Balance to pay: ₱350.00'));
  });

  testWidgets('notifying a customer without an email asks for one', (tester) async {
    final now = DateTime.now();
    final (db, _) = await pumpApp(tester, seed: (db) async {
      await addOrder(db, await addCustomer(db), now);
    });
    await tester.tapText('Ana Cruz');
    await tester.tapText('Notify customer');
    expect(find.text('Add an email for Ana Cruz first.'), findsOneWidget);
    await tester.fill('Email', 'ana@example.com, ben@example.com');
    await tester.tapText('Save customer');
    expect(find.text('Enter an email like ana@example.com'), findsOneWidget);
    await tester.fill('Email', 'ana@example.com');
    await tester.tapText('Save customer');
    expect(find.text('Notify customer'), findsOneWidget);
    expect((await db.select(db.customers).get()).single.email, 'ana@example.com');
  });
}
