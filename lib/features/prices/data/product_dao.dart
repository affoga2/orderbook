import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/database/tables.dart';

part 'product_dao.g.dart';

@DriftAccessor(tables: [Products])
class ProductDao extends DatabaseAccessor<AppDatabase> with _$ProductDaoMixin {
  ProductDao(super.db);

  Stream<List<Product>> watchAll() => (select(products)
        ..orderBy([(p) => OrderingTerm(expression: p.name.lower())]))
      .watch();

  Future<void> save(int? id, ProductsCompanion data) => id == null
      ? into(products).insert(data)
      : (update(products)..where((p) => p.id.equals(id))).write(data);

  Future<void> remove(int id) =>
      (delete(products)..where((p) => p.id.equals(id))).go();
}
