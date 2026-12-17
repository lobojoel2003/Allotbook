// Copyright 2026 The Allotbook Authors
// SPDX-License-Identifier: GPL-3.0-or-later

import 'package:material_ui/material_ui.dart';

/// Colors drawn from high-desert range: juniper, sage, red rock, and sand.
abstract final class Palette {
  static const juniper = Color(0xFF33503A);
  static const juniperDark = Color(0xFF1F3325);
  static const sage = Color(0xFFDCE5D1);
  static const sageDeep = Color(0xFF8FA37E);
  static const redRock = Color(0xFFB4532A);
  static const sand = Color(0xFFF6F2EA);
  static const dust = Color(0xFFEAE3D6);
  static const ink = Color(0xFF1E2421);
  static const stone = Color(0xFF5E655F);
  static const amber = Color(0xFF9A6A00);
  static const amberSoft = Color(0xFFFBEFD2);
  static const okSoft = Color(0xFFE3EEDB);
  static const errorSoft = Color(0xFFF9DEDA);
}

const _font = 'PublicSans';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Palette.juniper,
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFFA9C9A6) : Palette.juniper,
        onPrimary: dark ? Palette.juniperDark : Colors.white,
        tertiary: dark ? const Color(0xFFF0A985) : Palette.redRock,
        surface: dark ? const Color(0xFF151A17) : Palette.sand,
        onSurface: dark ? const Color(0xFFE6E8E3) : Palette.ink,
        surfaceContainerLowest: dark ? const Color(0xFF101411) : Colors.white,
        surfaceContainerLow: dark ? const Color(0xFF1B211D) : Colors.white,
        surfaceContainer: dark ? const Color(0xFF202722) : Palette.dust,
        surfaceContainerHigh: dark ? const Color(0xFF2A322C) : Palette.dust,
        onSurfaceVariant: dark ? const Color(0xFFB9C0B8) : Palette.stone,
        outlineVariant: dark
            ? const Color(0xFF3A433C)
            : const Color(0xFFD9D2C3),
      );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: _font,
    scaffoldBackgroundColor: scheme.surface,
    visualDensity: VisualDensity.standard,
  );
  final text = base.textTheme.apply(
    fontFamily: _font,
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );

  return base.copyWith(
    textTheme: text.copyWith(
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.5,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
      ),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: text.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      extendedTextStyle: text.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        fontFamily: _font,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      side: BorderSide(color: scheme.outlineVariant),
      labelStyle: text.labelLarge,
      showCheckmark: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        textStyle: text.labelLarge,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: scheme.onSurfaceVariant,
      titleTextStyle: text.titleMedium,
    ),
  );
}
