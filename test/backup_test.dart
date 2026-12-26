import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';
import 'package:orderbook/features/settings/data/backup.dart';

import 'helpers.dart';

void main() {
  late AppDatabase db;
  late Directory folder;

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('orderbook_test');
    await File('${folder.path}/123.jpg').writeAsBytes([1, 2, 3]);
    db = memoryDatabase();
    final ana = await addCustomer(db);
    final order = await addOrder(db, ana, DateTime(2030, 5, 6, 7), reminders: {60});
    await db.orderDao.addPayment(order, PaymentKind.downpayment, 5000);
    await db.productDao.save(
        null,
        ProductsCompanion.insert(
            name: 'Ube cake',
            category: 'Cakes',
            unit: 'pc',
            price: 45000,
            photo: const Value('123.jpg')));
    await db.recipeDao.save(null, RecipesCompanion.insert(name: 'Flan', servings: 2), const [
      RecipeIngredientsCompanion(
          name: Value('Egg'), quantity: Value(2), unit: Value('pc'), unitPrice: Value(800)),
    ]);
    await db.purchaseDao.addItems(await db.purchaseDao.create('Market'),
        [(name: 'Flour', quantity: 1.5, unit: 'kg', unitPrice: 6000)]);
  });
  tearDown(() async {
    await db.close();
    await folder.delete(recursive: true);
  });

  Map<String, dynamic> tables(String backup) =>
      (jsonDecode(backup) as Map<String, dynamic>)['tables'] as Map<String, dynamic>;

  test('a backup restores everything on another phone, photos included', () async {
    final backup = await exportBackup(db, folder);
    expect(tables(backup).values.every((rows) => (rows as List).isNotEmpty), isTrue);

    final other = memoryDatabase();
    addTearDown(other.close);
    await addOrder(other, await addCustomer(other, 'Old data'), DateTime(2020));
    final otherFolder = await folder.createTemp('other');
    await restoreBackup(other, otherFolder, backup);

    expect(tables(await exportBackup(other, otherFolder)), tables(backup));
    expect(await File('${otherFolder.path}/123.jpg').readAsBytes(), [1, 2, 3]);
  });

  test('a bad file changes nothing', () async {
    final before = tables(await exportBackup(db, folder));
    final broken = jsonDecode(await exportBackup(db, folder)) as Map<String, dynamic>;
    // An order that points at a customer who isn't in the file.
    (broken['tables'] as Map<String, dynamic>)['customers'] = <dynamic>[];
    for (final bad in ['', 'hello', '{}', '[]', '{"app":"orderbook","version":1}']) {
      await expectLater(restoreBackup(db, folder, bad), throwsFormatException);
    }
    await expectLater(
        restoreBackup(db, folder, jsonEncode(broken)), throwsA(anything));
    expect(tables(await exportBackup(db, folder)), before);
  });
}
