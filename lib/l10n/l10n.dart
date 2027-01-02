import 'package:flutter/widgets.dart';

import '../domain/models.dart';
import 'english.dart';

/// Zweisprachige Oberfläche. Deutsch steht im Code, Englisch in `english.dart`.
extension L10n on BuildContext {
  String get language => Localizations.localeOf(this).languageCode;
  bool get isEnglish => language == 'en';

  /// Übersetzt [german]. Unbekannte Texte, etwa Eingaben von Nutzern, bleiben unverändert.
  /// Platzhalter wie `{n}` werden aus [values] gefüllt.
  String tr(String german, [Map<String, Object> values = const {}]) {
    final text = isEnglish ? english[german] ?? german : german;
    return text.replaceAllMapped(
      RegExp(r'\{(\w+)\}'),
      (m) => values[m[1]]?.toString() ?? m[0]!,
    );
  }

  /// Übersetzt die Meldung einer Feldprüfung.
  FormFieldValidator<String> check(FormFieldValidator<String> validator) => (value) {
    final error = validator(value);
    return error == null ? null : tr(error);
  };

  String _decimal(double value, int digits) {
    final text = value.toStringAsFixed(digits);
    return isEnglish ? text : text.replaceAll('.', ',');
  }

  String distance(double meters) =>
      meters < 1000 ? '${meters.round()} m' : '${_decimal(meters / 1000, 1)} km';

  String coordinates(GeoPoint p) =>
      '${_decimal(p.lat, 5)} N, ${_decimal(p.lon, 5)} ${isEnglish ? 'E' : 'O'}';

  String date(DateTime value) {
    final d = value.toLocal();
    if (isEnglish) return '${d.day} ${_months[d.month - 1]} ${d.year}';
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
  }

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
}

String countLabel(int n, String one, String many) => '$n ${n == 1 ? one : many}';
