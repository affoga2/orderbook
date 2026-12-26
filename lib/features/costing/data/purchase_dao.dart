import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/database/tables.dart';
import '../../../core/line_item.dart';
import '../domain/purchase_details.dart';

part 'purchase_dao.g.dart';

@DriftAccessor(tables: [PurchaseLists, PurchaseItems])
class PurchaseDao extends DatabaseAccessor<AppDatabase> with _$PurchaseDaoMixin {
  PurchaseDao(super.db);

  /// Newest list first.
  Stream<List<PurchaseDetails>> watchAll() =>
      attachedDatabase.watchTables([purchaseLists, purchaseItems], getAll);

  Future<List<PurchaseDetails>> getAll() => transaction(() async {
        final items = await select(purchaseItems).get();
        final rows = await (select(purchaseLists)
              ..orderBy([(l) => OrderingTerm.desc(l.id)]))
            .get();
        return [
          for (final l in rows)
            PurchaseDetails(l, items.where((i) => i.listId == l.id).toList()),
        ];
      });

  Future<int> create(String name) =>
      into(purchaseLists).insert(PurchaseListsCompanion.insert(name: name));

  Future<void> rename(int id, String name) =>
      (update(purchaseLists)..where((l) => l.id.equals(id)))
          .write(PurchaseListsCompanion(name: Value(name)));

  Future<void> remove(int id) =>
      (delete(purchaseLists)..where((l) => l.id.equals(id))).go();

  Future<void> addItems(int listId, Iterable<LineInput> lines) =>
      batch((b) => b.insertAll(purchaseItems, [
            for (final l in lines)
              PurchaseItemsCompanion.insert(
                listId: listId,
                name: l.name,
                quantity: l.quantity,
                unit: l.unit,
                unitPrice: l.unitPrice,
              ),
          ]));

  /// Copies a list as a fresh one: nothing bought, no actual amounts.
  Future<int> duplicate(PurchaseDetails source) => transaction(() async {
        final id = await create('${source.list.name} (copy)');
        await addItems(id, [
          for (final i in source.items)
            (name: i.name, quantity: i.quantity, unit: i.unit, unitPrice: i.unitPrice),
        ]);
        return id;
      });

  Future<void> updateItem(int id, PurchaseItemsCompanion changes) =>
      (update(purchaseItems)..where((i) => i.id.equals(id))).write(changes);

  Future<void> removeItem(int id) =>
      (delete(purchaseItems)..where((i) => i.id.equals(id))).go();
}
