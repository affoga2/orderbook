import 'package:flutter/material.dart';

ThemeData appTheme(Brightness brightness) {
  const cobalt = Color(0xFF2340E0);
  const yellow = Color(0xFFFFD84D);
  const ink = Color(0xFF101A4D);
  final light = brightness == Brightness.light;
  Color pick(int onLight, int onDark) => Color(light ? onLight : onDark);

  // Cobalt for main actions, yellow for the add button and part-paid.
  final scheme = ColorScheme.fromSeed(seedColor: cobalt, brightness: brightness).copyWith(
    primary: pick(0xFF2340E0, 0xFF8C9DFF),
    onPrimary: pick(0xFFFFFFFF, 0xFF0B1026),
    primaryContainer: pick(0xFFE1E7FF, 0xFF26305C),
    onPrimaryContainer: pick(0xFF1D35BD, 0xFFB9C4FF),
    secondaryContainer: pick(0xFFE1E7FF, 0xFF26305C),
    onSecondaryContainer: pick(0xFF101A4D, 0xFFEEF1FF),
    tertiary: pick(0xFF7A5800, 0xFFFFD84D),
    onTertiary: pick(0xFFFFFFFF, 0xFF101A4D),
    tertiaryContainer: pick(0xFFFFF0B8, 0xFF4A3800),
    onTertiaryContainer: pick(0xFF5E4300, 0xFFFFE48A),
    error: pick(0xFFB3202F, 0xFFFFB3BB),
    onError: pick(0xFFFFFFFF, 0xFF541722),
    errorContainer: pick(0xFFFFE0E3, 0xFF541722),
    onErrorContainer: pick(0xFF8E1626, 0xFFFFC2C9),
    surface: pick(0xFFF3F5FC, 0xFF0B1026),
    onSurface: pick(0xFF101A4D, 0xFFEEF1FF),
    onSurfaceVariant: pick(0xFF565E85, 0xFFA9B2D9),
    surfaceContainerLowest: pick(0xFFFFFFFF, 0xFF0B1026),
    surfaceContainerLow: pick(0xFFF3F5FC, 0xFF11183A),
    surfaceContainer: pick(0xFFFFFFFF, 0xFF171E3D),
    surfaceContainerHigh: pick(0xFFFFFFFF, 0xFF171E3D),
    surfaceContainerHighest: pick(0xFFE1E7FF, 0xFF26305C),
    outline: pick(0xFF6F779E, 0xFF7F89B5),
    outlineVariant: pick(0xFFD5DBF2, 0xFF2C3664),
    inverseSurface: pick(0xFF101A4D, 0xFFEEF1FF),
    onInverseSurface: pick(0xFFFFFFFF, 0xFF0B1026),
    inversePrimary: pick(0xFF8C9DFF, 0xFF2340E0),
  );

  const tap = Size(64, 52);
  const buttonText = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
  // Flutter fades disabled chips itself, and no segmented button is ever disabled.
  Color onChoice(Set<WidgetState> states) => states.contains(WidgetState.selected)
      ? scheme.onInverseSurface
      : scheme.onSurface;

  return ThemeData(
    colorScheme: scheme,
    appBarTheme: const AppBarTheme(
      actionsPadding: EdgeInsets.only(right: 8),
      // The scroll tint would hide the circles behind the icon buttons.
      surfaceTintColor: Colors.transparent,
    ),
    listTileTheme: const ListTileThemeData(minTileHeight: 64),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    checkboxTheme: const CheckboxThemeData(shape: CircleBorder()),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainer,
      border: WidgetStateInputBorder.resolveWith((states) {
        final error = states.contains(WidgetState.error);
        final focused = states.contains(WidgetState.focused);
        return OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: error
                ? scheme.error
                : focused
                    ? scheme.primary
                    : scheme.outlineVariant,
            width: focused ? 2 : 1.5,
          ),
        );
      }),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: yellow,
      foregroundColor: ink,
      shape: StadiumBorder(),
      extendedTextStyle: buttonText,
    ),
    filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: tap, textStyle: buttonText)),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: tap,
        textStyle: buttonText,
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        side: BorderSide.none,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
            minimumSize: const Size(64, 48), textStyle: buttonText)),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
      ),
    ),
    chipTheme: ChipThemeData(
      color: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? scheme.inverseSurface
              : scheme.surfaceContainer),
      labelStyle: TextStyle(color: WidgetStateColor.resolveWith(onChoice)),
      checkmarkColor: scheme.onInverseSurface,
      side: BorderSide.none,
      shape: const StadiumBorder(),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) =>
            states.contains(WidgetState.selected)
                ? scheme.inverseSurface
                : scheme.primaryContainer),
        foregroundColor: WidgetStateProperty.resolveWith(onChoice),
        side: const WidgetStatePropertyAll(BorderSide.none),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.primaryContainer,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? scheme.primary
              : scheme.onSurfaceVariant)),
      // Six tabs have to fit side by side on a small phone.
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11,
          overflow: TextOverflow.ellipsis,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
