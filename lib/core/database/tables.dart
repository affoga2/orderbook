import 'package:drift/drift.dart';

enum CustomerTag { newCustomer, regular }

enum OrderStatus { pending, confirmed, done, cancelled }

enum Fulfilment { pickup, delivery }

enum PaymentKind { downpayment, balance }

// All money columns are whole centavos.

class Customers extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get phone => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get address => text().nullable()();
  TextColumn get notes => text().nullable()();
  TextColumn get tag =>
      textEnum<CustomerTag>().withDefault(Constant(CustomerTag.newCustomer.name))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class Products extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get category => text()();
  TextColumn get unit => text()();
  IntColumn get price => integer()();
  TextColumn get notes => text().nullable()();

  /// File name inside the app's photo folder.
  TextColumn get photo => text().nullable()();
}

class Orders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get customerId =>
      integer().references(Customers, #id, onDelete: KeyAction.restrict)();
  DateTimeColumn get scheduledAt => dateTime()();
  TextColumn get status => textEnum<OrderStatus>()();
  TextColumn get fulfilment => textEnum<Fulfilment>()();
  IntColumn get deliveryFee => integer().withDefault(const Constant(0))();
  TextColumn get notes => text().nullable()();
  BoolColumn get itemsPrepared => boolean().withDefault(const Constant(false))();
  BoolColumn get handedOver => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class OrderItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId =>
      integer().references(Orders, #id, onDelete: KeyAction.cascade)();
  IntColumn get productId =>
      integer().nullable().references(Products, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();
  TextColumn get unit => text()();
  RealColumn get quantity => real()();
  IntColumn get unitPrice => integer()();
}

class Payments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId =>
      integer().references(Orders, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => textEnum<PaymentKind>()();
  IntColumn get amount => integer()();
  DateTimeColumn get paidAt => dateTime().withDefault(currentDateAndTime)();
}

class Reminders extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get orderId =>
      integer().references(Orders, #id, onDelete: KeyAction.cascade)();
  IntColumn get minutesBefore => integer()();
}

class Recipes extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  IntColumn get servings => integer()();
  TextColumn get photo => text().nullable()();

  /// One step per line.
  TextColumn get steps => text().withDefault(const Constant(''))();
  IntColumn get productId =>
      integer().nullable().references(Products, #id, onDelete: KeyAction.setNull)();
}

class RecipeIngredients extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get recipeId =>
      integer().references(Recipes, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  IntColumn get unitPrice => integer()();
  BoolColumn get checked => boolean().withDefault(const Constant(false))();
}

class PurchaseLists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

class PurchaseItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get listId =>
      integer().references(PurchaseLists, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  RealColumn get quantity => real()();
  TextColumn get unit => text()();
  IntColumn get unitPrice => integer()();

  /// What the whole line really cost; null means "same as the estimate".
  IntColumn get actualPaid => integer().nullable()();
  BoolColumn get bought => boolean().withDefault(const Constant(false))();
}
