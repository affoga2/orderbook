import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/notifications/reminder_service.dart';
import 'core/widgets/photo.dart';
import 'features/settings/data/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final preferences = await SharedPreferences.getInstance();
  final documents = await getApplicationDocumentsDirectory();
  final photos = await Directory('${documents.path}/photos').create();
  final reminders = ReminderService();
  final tappedOrder = await reminders.init(openOrder);

  runApp(ProviderScope(
    overrides: [
      preferencesProvider.overrideWithValue(preferences),
      photoFolderProvider.overrideWithValue(photos),
      reminderServiceProvider.overrideWithValue(reminders),
    ],
    child: const OrderbookApp(),
  ));
  if (tappedOrder != null) {
    WidgetsBinding.instance.addPostFrameCallback((_) => openOrder(tappedOrder));
  }
}
