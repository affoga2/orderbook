import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/database/tables.dart';

part 'customer_dao.g.dart';

@DriftAccessor(tables: [Customers])
class CustomerDao extends DatabaseAccessor<AppDatabase> with _$CustomerDaoMixin {
  CustomerDao(super.db);

  Stream<List<Customer>> watchAll() => (select(customers)
        ..orderBy([(c) => OrderingTerm(expression: c.name.lower())]))
      .watch();

  Future<Customer> save(int? id, CustomersCompanion data) async {
    if (id == null) return into(customers).insertReturning(data);
    final rows = await (update(customers)..where((c) => c.id.equals(id)))
        .writeReturning(data);
    return rows.single;
  }

  /// Fails while the customer still has orders.
  Future<void> remove(int id) =>
      (delete(customers)..where((c) => c.id.equals(id))).go();
}
