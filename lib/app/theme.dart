import 'package:flutter/material.dart';

const ink = Color(0xFF101918);
const mint = Color(0xFF53DCC0);
const paper = Color(0xFFF7F7F2);
const teal = Color(0xFF007568);

ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final colors = ColorScheme.fromSeed(seedColor: teal, brightness: b).copyWith(
    surface: dark ? ink : paper,
    onSurface: dark ? paper : ink,
    surfaceContainerLow: dark ? const Color(0xFF1B2725) : Colors.white,
    primary: dark ? mint : teal,
    onPrimary: dark ? ink : Colors.white,
    primaryContainer: dark ? const Color(0xFF153D35) : const Color(0xFFD6F5EB),
    onPrimaryContainer: dark ? mint : const Color(0xFF00483E),
    tertiary: dark ? const Color(0xFFFFC06D) : const Color(0xFF8E5100),
    outlineVariant: dark ? const Color(0xFF354541) : const Color(0xFFD6DDD8),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: colors, fontFamily: 'Manrope');
  final t = base.textTheme;
  final border = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
  return base.copyWith(
    textTheme: t.copyWith(
      titleLarge: t.titleLarge!.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.7),
      titleMedium: t.titleMedium!.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.2),
      bodyLarge: t.bodyLarge!.copyWith(height: 1.5),
    ),
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 20,
      titleTextStyle: t.titleLarge!.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -.5,
      ),
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: border,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: border,
        minimumSize: const Size(48, 56),
        textStyle: t.titleMedium!.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      helperMaxLines: 4,
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.zero),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, space: 32),
  );
}

/// Keeps forms and transcript lines readable on wide screens.
class StudioBody extends StatelessWidget {
  const StudioBody({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: child),
    ),
  );
}
