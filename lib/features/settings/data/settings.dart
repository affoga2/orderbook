import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// [regularAfter]: orders a customer needs before "Regular" is suggested.
typedef Settings = ({ThemeMode theme, int regularAfter});

/// Set in main() once preferences have loaded.
final preferencesProvider =
    Provider<SharedPreferences>((ref) => throw UnimplementedError());

class SettingsNotifier extends Notifier<Settings> {
  static const _theme = 'theme', _regularAfter = 'regularAfter';

  SharedPreferences get _prefs => ref.read(preferencesProvider);

  @override
  Settings build() => (
        theme: ThemeMode.values.asNameMap()[_prefs.getString(_theme)] ??
            ThemeMode.system,
        regularAfter: _prefs.getInt(_regularAfter) ?? 3,
      );

  Future<void> setTheme(ThemeMode theme) async {
    state = (theme: theme, regularAfter: state.regularAfter);
    await _prefs.setString(_theme, theme.name);
  }

  Future<void> setRegularAfter(int orders) async {
    state = (theme: state.theme, regularAfter: orders);
    await _prefs.setInt(_regularAfter, orders);
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, Settings>(SettingsNotifier.new);
