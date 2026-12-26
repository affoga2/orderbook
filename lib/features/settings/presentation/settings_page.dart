import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/database/database.dart';
import '../../../core/files.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo.dart';
import '../data/backup.dart';
import '../data/settings.dart';

class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Settings',
        icon: const Icon(Icons.settings_outlined),
        onPressed: () => openPage(context, const SettingsPage()),
      );
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(children: [
        const SectionTitle('Appearance'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton(
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('Phone')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {settings.theme},
            onSelectionChanged: (s) => notifier.setTheme(s.single),
          ),
        ),
        const SectionTitle('Customers'),
        ListTile(
          title: const Text('Suggest "Regular" after'),
          subtitle: Text(
              settings.regularAfter == 1 ? '1 order' : '${settings.regularAfter} orders'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: 'Fewer orders',
              icon: const Icon(Icons.remove),
              onPressed: settings.regularAfter > 1
                  ? () => notifier.setRegularAfter(settings.regularAfter - 1)
                  : null,
            ),
            IconButton(
              tooltip: 'More orders',
              icon: const Icon(Icons.add),
              onPressed: () => notifier.setRegularAfter(settings.regularAfter + 1),
            ),
          ]),
        ),
        const SectionTitle('Your data'),
        ListTile(
          leading: const Icon(Icons.save_outlined),
          title: const Text('Back up to a file'),
          subtitle: const Text('Everything stays only on this phone, so back up often'),
          onTap: () => _backup(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.restore),
          title: const Text('Restore from a file'),
          subtitle: const Text('Replaces everything in the app'),
          onTap: () => _restore(context, ref),
        ),
      ]),
    );
  }

  Future<void> _backup(BuildContext context, WidgetRef ref) async {
    try {
      final text =
          await exportBackup(ref.read(databaseProvider), ref.read(photoFolderProvider));
      final day = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final saved =
          await saveTextFile('orderbook-backup-$day.json', text, 'application/json');
      if (saved && context.mounted) showMessage(context, 'Backup saved');
    } catch (e) {
      if (context.mounted) showMessage(context, "Couldn't save the backup: $e");
    }
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final db = ref.read(databaseProvider);
    final photos = ref.read(photoFolderProvider);
    try {
      final text = await pickTextFile();
      if (text == null || !context.mounted) return;
      final sure = await confirm(
        context,
        title: 'Replace everything?',
        detail: 'All orders, customers, prices, recipes and lists now in the app '
            "are replaced by the backup. This can't be undone.",
        action: 'Replace',
      );
      if (!sure) return;
      await restoreBackup(db, photos, text);
      if (context.mounted) showMessage(context, 'Backup restored');
    } on FormatException {
      if (context.mounted) showMessage(context, "This file isn't an Orderbook backup.");
    } catch (e) {
      if (context.mounted) showMessage(context, "Couldn't restore. Nothing was changed: $e");
    }
  }
}
