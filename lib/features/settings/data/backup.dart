import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';

const _version = 1;

/// Parents come before the tables that point at them.
List<(String, TableInfo, Insertable<dynamic> Function(Map<String, dynamic>))> _tables(
        AppDatabase db) =>
    [
      ('customers', db.customers, Customer.fromJson),
      ('products', db.products, Product.fromJson),
      ('orders', db.orders, Order.fromJson),
      ('orderItems', db.orderItems, OrderItem.fromJson),
      ('payments', db.payments, Payment.fromJson),
      ('reminders', db.reminders, Reminder.fromJson),
      ('recipes', db.recipes, Recipe.fromJson),
      ('recipeIngredients', db.recipeIngredients, RecipeIngredient.fromJson),
      ('purchaseLists', db.purchaseLists, PurchaseList.fromJson),
      ('purchaseItems', db.purchaseItems, PurchaseItem.fromJson),
    ];

/// Everything in the database, plus the photos it uses, as one JSON text.
Future<String> exportBackup(AppDatabase db, Directory photoFolder) async {
  final tables = await db.transaction(() async => {
        for (final (name, table, _) in _tables(db))
          name: [
            for (final row in await db.select(table).get()) (row as DataClass).toJson(),
          ],
      });
  final photos = <String, String>{};
  for (final row in [...tables['products']!, ...tables['recipes']!]) {
    final name = row['photo'] as String?;
    if (name == null) continue;
    final file = File('${photoFolder.path}/$name');
    if (await file.exists()) photos[name] = base64Encode(await file.readAsBytes());
  }
  return jsonEncode({
    'app': 'orderbook',
    'version': _version,
    'exportedAt': DateTime.now().toIso8601String(),
    'tables': tables,
    'photos': photos,
  });
}

/// Replaces everything with the backup. Throws [FormatException] for a file
/// that isn't a usable backup, and then leaves the current data untouched.
Future<void> restoreBackup(AppDatabase db, Directory photoFolder, String text) async {
  final Map<TableInfo, List<Insertable<dynamic>>> rows;
  final Map<String, List<int>> photos;
  try {
    final data = jsonDecode(text) as Map<String, dynamic>;
    if (data['app'] != 'orderbook' || data['version'] != _version) {
      throw const FormatException();
    }
    final tables = data['tables'] as Map<String, dynamic>;
    rows = {
      for (final (name, table, fromJson) in _tables(db))
        table: [
          for (final row in tables[name] as List) fromJson(row as Map<String, dynamic>),
        ],
    };
    photos = {
      for (final MapEntry(:key, :value) in (data['photos'] as Map<String, dynamic>).entries)
        // Only names this app makes, so a file can't write outside the folder.
        if (RegExp(r'^\d+\.jpg$').hasMatch(key)) key: base64Decode(value as String),
    };
  } catch (_) {
    throw const FormatException("This file isn't an Orderbook backup.");
  }

  for (final MapEntry(:key, :value) in photos.entries) {
    await File('${photoFolder.path}/$key').writeAsBytes(value);
  }
  await db.transaction(() async {
    for (final table in rows.keys.toList().reversed) {
      await db.delete(table).go();
    }
    await db.batch((b) {
      for (final MapEntry(:key, :value) in rows.entries) {
        b.insertAll(key, value);
      }
    });
  });
}
