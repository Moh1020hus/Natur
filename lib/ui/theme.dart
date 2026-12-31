import 'package:material_ui/material_ui.dart';

import '../domain/models.dart';

ThemeData buildTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF2F5D3A),
    brightness: brightness,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Roboto',
    inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

const _light = [0xFF3E7B45, 0xFF8BAA3F, 0xFFC99A2E, 0xFFB0502D, 0xFF6E625A];
const _dark = [0xFF6FB173, 0xFFB2CB63, 0xFFE0B551, 0xFFDA7552, 0xFF9C8F86];

/// Feste Farbskala je Schadstufe, unabhängig vom Farbschema.
Color conditionColor(BuildContext context, Condition? condition) => condition == null
    ? Theme.of(context).colorScheme.outline
    : Color(
        (Theme.of(context).brightness == Brightness.dark
            ? _dark
            : _light)[condition.index],
      );
