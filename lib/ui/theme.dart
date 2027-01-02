import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

/// Farben der Illustrationen. Das Farbschema unten ist daraus abgeleitet.
abstract final class Palette {
  static const mist = Color(0xFFE8F0E5);
  static const sage = Color(0xFFB4C9AA);
  static const paleSage = Color(0xFFCCDAC6);
  static const slate = Color(0xFF2C4049);
  static const slateLight = Color(0xFF3D5561);
  static const slateDeep = Color(0xFF1B2930);
  static const sky = Color(0xFF75B6D6);
  static const leaf = Color(0xFF4C946E);
  static const moss = Color(0xFF528042);
  static const mossLight = Color(0xFF86B47A);
  static const coral = Color(0xFFF18384);
  static const sun = Color(0xFFFDC323);
  static const amber = Color(0xFFD28743);
  static const plum = Color(0xFF551A2C);
}

final _lightScheme =
    ColorScheme.fromSeed(
      seedColor: Palette.slate,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ).copyWith(
      primary: const Color(0xFF1B6283),
      onPrimary: Colors.white,
      primaryContainer: Palette.sky,
      onPrimaryContainer: Palette.slateDeep,
      secondary: const Color(0xFF2F6E4E),
      onSecondary: Colors.white,
      secondaryContainer: Palette.paleSage,
      onSecondaryContainer: Palette.slate,
      tertiary: const Color(0xFFA33F45),
      onTertiary: Colors.white,
      tertiaryContainer: const Color(0xFFFAD0CC),
      onTertiaryContainer: Palette.plum,
      surface: Palette.mist,
      onSurface: Palette.slate,
      onSurfaceVariant: const Color(0xFF4A5F68),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: const Color(0xFFF6F9F4),
      surfaceContainer: Colors.white,
      surfaceContainerHigh: const Color(0xFFF6F9F4),
      surfaceContainerHighest: const Color(0xFFDAE5D5),
      outline: const Color(0xFF6A7F80),
      outlineVariant: const Color(0xFFBFCFBB),
      inverseSurface: Palette.slate,
      onInverseSurface: Palette.mist,
      surfaceTint: Colors.transparent,
    );

final _darkScheme =
    ColorScheme.fromSeed(
      seedColor: Palette.slate,
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ).copyWith(
      primary: const Color(0xFF8FC9E4),
      onPrimary: Palette.slateDeep,
      primaryContainer: Palette.sky,
      onPrimaryContainer: Palette.slateDeep,
      secondary: const Color(0xFF8CC7A5),
      onSecondary: Palette.slateDeep,
      secondaryContainer: const Color(0xFF3F6654),
      onSecondaryContainer: Palette.mist,
      tertiary: const Color(0xFFF5A3A2),
      onTertiary: Palette.plum,
      tertiaryContainer: const Color(0xFF74323C),
      onTertiaryContainer: const Color(0xFFFAD0CC),
      surface: const Color(0xFF22323A),
      onSurface: Palette.mist,
      onSurfaceVariant: const Color(0xFFBCCBC4),
      surfaceContainerLowest: Palette.slateDeep,
      surfaceContainerLow: Palette.slate,
      surfaceContainer: Palette.slate,
      surfaceContainerHigh: const Color(0xFF344A54),
      surfaceContainerHighest: Palette.slateLight,
      outline: const Color(0xFF8CA09F),
      outlineVariant: const Color(0xFF4B626C),
      inverseSurface: Palette.mist,
      onInverseSurface: Palette.slate,
      surfaceTint: Colors.transparent,
    );

ThemeData buildTheme(Brightness brightness) {
  final isLight = brightness == Brightness.light;
  final scheme = isLight ? _lightScheme : _darkScheme;
  final base = ThemeData(
    colorScheme: scheme,
    fontFamily: 'Gabarito',
    fontFamilyFallback: const ['Roboto'],
  );
  // Gabarito ist rund und kräftig wie die Illustrationen. Es läuft enger als
  // Roboto, daher größere Stufen und ohne die Sperrung der Material-Vorgaben.
  TextStyle? type(TextStyle? style, double size, double height, [int weight = 400]) =>
      style?.copyWith(
        fontSize: size,
        height: height,
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        letterSpacing: size >= 28 ? -0.4 : 0,
      );
  final t = base.textTheme;
  final text = t.copyWith(
    displaySmall: type(t.displaySmall, 38, 1.05, 700),
    headlineSmall: type(t.headlineSmall, 29, 1.12, 700),
    titleLarge: type(t.titleLarge, 23, 1.2, 700),
    titleMedium: type(t.titleMedium, 18, 1.3, 700),
    titleSmall: type(t.titleSmall, 16, 1.3, 500),
    bodyLarge: type(t.bodyLarge, 17, 1.4),
    bodyMedium: type(t.bodyMedium, 15, 1.4),
    bodySmall: type(t.bodySmall, 13.5, 1.4),
    labelLarge: type(t.labelLarge, 16, 1.25, 500),
    labelMedium: type(t.labelMedium, 13.5, 1.3, 500),
    labelSmall: type(t.labelSmall, 12, 1.3),
  );
  const buttonSize = Size(64, 52);
  final field = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: BorderSide(color: scheme.outline),
  );
  return base.copyWith(
    textTheme: text,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      scrolledUnderElevation: 0,
      titleTextStyle: text.titleLarge?.copyWith(color: scheme.onSurface),
    ),
    // Himmelblaue Pille mit dunkler Schrift: Weiß wäre darauf schlecht lesbar.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, textStyle: text.labelLarge),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: buttonSize),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primaryContainer,
      foregroundColor: scheme.onPrimaryContainer,
      extendedTextStyle: text.labelLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: field,
      enabledBorder: field,
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: scheme.surfaceContainer),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: scheme.surfaceContainer,
      indicatorColor: scheme.secondaryContainer,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

/// Hauptaktion in Himmelblau. Tonale Knöpfe behalten so ihre eigene Farbe.
ButtonStyle primaryActionStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: scheme.primaryContainer,
    foregroundColor: scheme.onPrimaryContainer,
  );
}

const _light = [
  Palette.leaf,
  Color(0xFF9DB83F),
  Color(0xFFE9A820),
  Color(0xFFE2605F),
  Palette.plum,
];
const _dark = [
  Color(0xFF6DBB91),
  Color(0xFFBDD36A),
  Palette.sun,
  Palette.coral,
  Color(0xFFB98A98),
];

/// Feste Farbskala je Schadstufe, unabhängig vom Farbschema.
Color conditionColor(BuildContext context, Condition? condition) => condition == null
    ? Theme.of(context).colorScheme.outline
    : (Theme.of(context).brightness == Brightness.dark ? _dark : _light)[condition.index];
