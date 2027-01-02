import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kronendach/domain/models.dart';
import 'package:kronendach/l10n/english.dart';

void main() {
  test('jeder deutsche Text im Code hat eine englische Fassung', () {
    final used = <String>{
      ...speciesOptions,
      deletedAccountName,
      for (final c in Condition.values) ...[c.label, c.description],
    };
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.contains('l10n'));
    // Texte in tr(…) und AppException(…), dazu alles mit Umlaut außerhalb langer Sondertexte.
    final calls = RegExp(r"(?:\btr|AppException)\(\s*'([^'$]+)'");
    final umlauts = RegExp(r"'([^'$\n]*[äöüÄÖÜß][^'$\n]*)'");
    for (final file in files) {
      final source = file.readAsStringSync();
      used.addAll(calls.allMatches(source).map((m) => m[1]!));
      if (!RegExp('legal_page|demo_repository|care_request').hasMatch(file.path)) {
        final code = source.replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
        used.addAll(umlauts.allMatches(code).map((m) => m[1]!));
      }
    }
    expect(used.length, greaterThan(150));
    expect(used.where((text) => !english.containsKey(text)), isEmpty);
  });

  test('Platzhalter stimmen in beiden Sprachen überein', () {
    Set<String> names(String s) =>
        RegExp(r'\{\w+\}').allMatches(s).map((m) => m[0]!).toSet();
    for (final MapEntry(:key, :value) in english.entries) {
      expect(names(value), names(key), reason: key);
    }
  });
}
