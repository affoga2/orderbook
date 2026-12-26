import 'dart:async';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/costing/data/purchase_dao.dart';
import '../../features/customers/data/customer_dao.dart';
import '../../features/prices/data/product_dao.dart';
import '../../features/recipes/data/recipe_dao.dart';
import '../../features/schedule/data/order_dao.dart';
import 'tables.dart';

export 'tables.dart' show CustomerTag, OrderStatus, Fulfilment, PaymentKind;

part 'database.g.dart';

@DriftDatabase(
  tables: [
    Customers, Products, Orders, OrderItems, Payments, Reminders, //
    Recipes, RecipeIngredients, PurchaseLists, PurchaseItems,
  ],
  daos: [CustomerDao, ProductDao, OrderDao, RecipeDao, PurchaseDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'orderbook'));

  /// Runs [load] now and again after every change to [tables].
  ///
  /// Not customSelect().watch().asyncMap(): that stops updating for good once
  /// Riverpod has paused it under a covered page.
  Stream<T> watchTables<T>(List<TableInfo> tables, Future<T> Function() load) {
    StreamSubscription<void>? updates;
    late final StreamController<void> changes;
    changes = StreamController<void>(
      onListen: () {
        updates = tableUpdates(TableUpdateQuery.onAllTables(tables))
            .listen((_) => changes.add(null));
        changes.add(null);
      },
      onCancel: () => updates?.cancel(),
    );
    return changes.stream.asyncMap((_) => load());
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onUpgrade: (m, from, _) async {
          if (from < 2) await m.addColumn(customers, customers.email);
        },
        beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
      );
}

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});
