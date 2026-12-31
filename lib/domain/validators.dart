/// Feldprüfungen, im Format von [FormFieldValidator]: null heißt gültig.
String? validatePseudonym(String? value) {
  final length = (value ?? '').trim().length;
  if (length < 3) return 'Mindestens 3 Zeichen';
  if (length > 24) return 'Höchstens 24 Zeichen';
  return null;
}

String? validateEmail(String? value) =>
    RegExp(r'^\S+@\S+\.\S+$').hasMatch((value ?? '').trim())
    ? null
    : 'Gib eine gültige E-Mail-Adresse ein';

String? validateNewPassword(String? value) =>
    (value ?? '').length < 8 ? 'Mindestens 8 Zeichen' : null;

String? validateMessage(String? value) =>
    (value ?? '').trim().length < 5 ? 'Schreib mindestens ein paar Worte' : null;

String? validateOptionalInt(String? value, {required int min, required int max}) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return null;
  final number = int.tryParse(text);
  if (number == null) return 'Ganze Zahl eingeben';
  return number < min || number > max ? 'Zwischen $min und $max' : null;
}

String? validatePostcode(String? value) =>
    RegExp(r'^\d{5}$').hasMatch((value ?? '').trim())
    ? null
    : 'Gib eine Postleitzahl mit 5 Ziffern ein';

/// E-Mail-Adresse oder Telefonnummer mit mindestens 6 Ziffern.
String? validateContact(String? value) {
  final text = (value ?? '').trim();
  final isPhone =
      RegExp(r'^[+\d][\d\s()/-]*$').hasMatch(text) &&
      RegExp(r'\d').allMatches(text).length >= 6;
  return isPhone || validateEmail(text) == null
      ? null
      : 'Gib eine Telefonnummer oder E-Mail-Adresse ein';
}
