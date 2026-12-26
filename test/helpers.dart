import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orderbook/app.dart';
import 'package:orderbook/core/database/database.dart';
import 'package:orderbook/core/notifications/reminder_service.dart';
import 'package:orderbook/core/widgets/photo.dart';
import 'package:orderbook/features/schedule/domain/order_details.dart';
import 'package:orderbook/features/settings/data/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FakeReminders implements ReminderService {
  List<OrderDetails> lastSync = [];

  @override
  Future<int?> init(void Function(int) onTap) async => null;
  @override
  Future<bool> requestPermission() async => true;
  @override
  Future<void> sync(List<OrderDetails> orders) async => lastSync = orders;
}

AppDatabase memoryDatabase() => AppDatabase(DatabaseConnection(
      NativeDatabase.memory(),
      closeStreamsSynchronously: true,
    ));

/// Starts the whole app on an in-memory database, sized like a small phone.
Future<(AppDatabase, FakeReminders)> pumpApp(
  WidgetTester tester, {
  Future<void> Function(AppDatabase)? seed,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final db = memoryDatabase();
  addTearDown(db.close);
  await seed?.call(db);
  final reminders = FakeReminders();
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(preferences),
      databaseProvider.overrideWithValue(db),
      photoFolderProvider.overrideWithValue(Directory.systemTemp),
      reminderServiceProvider.overrideWithValue(reminders),
    ],
    child: const OrderbookApp(),
  ));
  await tester.pumpAndSettle();
  return (db, reminders);
}

Future<Customer> addCustomer(AppDatabase db, [String name = 'Ana Cruz']) =>
    db.customerDao.save(null, CustomersCompanion.insert(name: name));

/// An order of 2 × ₱150 cakes, plus [fee].
Future<int> addOrder(
  AppDatabase db,
  Customer customer,
  DateTime when, {
  OrderStatus status = OrderStatus.pending,
  int fee = 0,
  Set<int> reminders = const {},
}) =>
    db.orderDao.save(
      order: OrdersCompanion.insert(
        customerId: customer.id,
        scheduledAt: when,
        status: status,
        fulfilment: fee > 0 ? Fulfilment.delivery : Fulfilment.pickup,
        deliveryFee: Value(fee),
      ),
      items: const [
        OrderItemsCompanion(
          name: Value('Cake'),
          unit: Value('pc'),
          quantity: Value(2),
          unitPrice: Value(15000),
        ),
      ],
      reminderMinutes: reminders,
    );

extension Taps on WidgetTester {
  Future<void> tapText(String text) => tapOn(find.text(text));

  Future<void> tapOn(Finder finder) async {
    await _reveal(finder);
    await ensureVisible(finder.first);
    await pumpAndSettle();
    await tap(finder.first);
    await pumpAndSettle();
  }

  Future<void> fill(String label, String text) async {
    final field = find.widgetWithText(TextFormField, label);
    await _reveal(field);
    await enterText(field.last, text);
    await pump();
  }

  /// Scrolls the page down when [finder] is still below the fold.
  Future<void> _reveal(Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await dragUntilVisible(finder, find.byType(ListView).last, const Offset(0, -150));
    }
  }
}
