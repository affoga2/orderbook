// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'purchase_dao.dart';

// ignore_for_file: type=lint
mixin _$PurchaseDaoMixin on DatabaseAccessor<AppDatabase> {
  $PurchaseListsTable get purchaseLists => attachedDatabase.purchaseLists;
  $PurchaseItemsTable get purchaseItems => attachedDatabase.purchaseItems;
  PurchaseDaoManager get managers => PurchaseDaoManager(this);
}

class PurchaseDaoManager {
  final _$PurchaseDaoMixin _db;
  PurchaseDaoManager(this._db);
  $$PurchaseListsTableTableManager get purchaseLists =>
      $$PurchaseListsTableTableManager(_db.attachedDatabase, _db.purchaseLists);
  $$PurchaseItemsTableTableManager get purchaseItems =>
      $$PurchaseItemsTableTableManager(_db.attachedDatabase, _db.purchaseItems);
}
