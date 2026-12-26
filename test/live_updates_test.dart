import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/core/database/database.dart';

import 'helpers.dart';

void main() {
  final saves = <String, Future<void> Function(AppDatabase, String)>{
    'Prices': (db, name) => db.productDao.save(null,
        ProductsCompanion.insert(name: name, category: 'c', unit: 'pc', price: 1)),
    'Recipes': (db, name) => db.recipeDao
        .save(null, RecipesCompanion.insert(name: name, servings: 1), const []),
    'Costing': (db, name) => db.purchaseDao.create(name),
    'Customers': (db, name) => addCustomer(db, name),
  };
  for (final MapEntry(key: tab, value: save) in saves.entries) {
    testWidgets('$tab shows what was saved while another page covered it',
        (tester) async {
      final (db, _) = await pumpApp(tester);
      await tester.tapText(tab);
      for (final name in ['First', 'Second']) {
        await tester.tapOn(find.byTooltip('Settings'));
        await save(db, name);
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text(name), findsOneWidget);
      }
    });
  }
}
