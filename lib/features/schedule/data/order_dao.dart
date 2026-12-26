import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/database/tables.dart';
import '../domain/order_details.dart';

part 'order_dao.g.dart';

@DriftAccessor(tables: [Orders, OrderItems, Payments, Reminders, Customers])
class OrderDao extends DatabaseAccessor<AppDatabase> with _$OrderDaoMixin {
  OrderDao(super.db);

  /// Every order with its details, oldest first; emits again on any change.
  // shortcut: loads all orders into memory, add date-bounded queries past ~10k orders
  Stream<List<OrderDetails>> watchAll() => attachedDatabase.watchTables(
      [orders, orderItems, payments, reminders, customers], getAll);

  Future<List<OrderDetails>> getAll() => transaction(() async {
        final byId = {for (final c in await select(customers).get()) c.id: c};
        final items = _group(await select(orderItems).get(), (i) => i.orderId);
        final paid = _group(await select(payments).get(), (p) => p.orderId);
        final alerts = _group(await select(reminders).get(), (r) => r.orderId);
        final rows = await (select(orders)
              ..orderBy([(o) => OrderingTerm(expression: o.scheduledAt)]))
            .get();
        return [
          for (final o in rows)
            OrderDetails(
              order: o,
              customer: byId[o.customerId]!,
              items: items[o.id] ?? const [],
              payments: paid[o.id] ?? const [],
              reminders: alerts[o.id] ?? const [],
            ),
        ];
      });

  static Map<int, List<T>> _group<T>(List<T> rows, int Function(T) key) {
    final groups = <int, List<T>>{};
    for (final row in rows) {
      (groups[key(row)] ??= []).add(row);
    }
    return groups;
  }

  /// Creates the order, or updates [id], replacing its items and reminders.
  Future<int> save({
    int? id,
    required OrdersCompanion order,
    required List<OrderItemsCompanion> items,
    required Set<int> reminderMinutes,
  }) =>
      transaction(() async {
        final int orderId;
        if (id == null) {
          orderId = await into(orders).insert(order);
        } else {
          orderId = id;
          await (update(orders)..where((o) => o.id.equals(id))).write(order);
          await (delete(orderItems)..where((i) => i.orderId.equals(id))).go();
          await (delete(reminders)..where((r) => r.orderId.equals(id))).go();
        }
        await batch((b) {
          b.insertAll(orderItems, [
            for (final i in items) i.copyWith(orderId: Value(orderId)),
          ]);
          b.insertAll(reminders, [
            for (final m in reminderMinutes)
              RemindersCompanion.insert(orderId: orderId, minutesBefore: m),
          ]);
        });
        return orderId;
      });

  /// Done and "delivered/picked up" always go together.
  Future<void> setStatus(int id, OrderStatus status) => _write(
        id,
        OrdersCompanion(
          status: Value(status),
          handedOver: Value(status == OrderStatus.done),
        ),
      );

  Future<void> setPrepared(int id, bool value) =>
      _write(id, OrdersCompanion(itemsPrepared: Value(value)));

  Future<void> _write(int id, OrdersCompanion changes) =>
      (update(orders)..where((o) => o.id.equals(id))).write(changes);

  Future<void> remove(int id) =>
      (delete(orders)..where((o) => o.id.equals(id))).go();

  Future<void> addPayment(int orderId, PaymentKind kind, int amount) =>
      into(payments).insert(PaymentsCompanion.insert(
          orderId: orderId, kind: kind, amount: amount));

  Future<void> removePayment(int id) =>
      (delete(payments)..where((p) => p.id.equals(id))).go();
}
