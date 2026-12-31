import 'package:material_ui/material_ui.dart';

import 'common.dart';

// TODO(vor dem Start mit echten Nutzern): Platzhalter in eckigen Klammern ersetzen
// und die Datenschutzhinweise rechtlich prüfen lassen.
const _imprint = [
  ('Angaben gemäß § 5 DDG', '[Name des Anbieters]\n[Straße und Hausnummer]\n[PLZ Ort]'),
  ('Kontakt', 'E-Mail: [kontakt@…]'),
  ('Verantwortlich für den Inhalt', '[Name, Anschrift]'),
];

const _privacy = [
  ('Verantwortlicher', '[Name und Kontakt, siehe Impressum]'),
  (
    'Welche Daten wir speichern',
    'E-Mail-Adresse, verschlüsselt gespeichertes Kennwort und Pseudonym für dein Konto. '
        'Von dir erfasste Bäume mit Standort, Fotos, Bewertungen und dein Feedback.',
  ),
  (
    'Was andere sehen',
    'Nur dein Pseudonym und deine Beiträge. Deine E-Mail-Adresse bleibt privat. '
        'Fotos sind über ihren Link öffentlich abrufbar. Achte darauf, dass keine Personen zu sehen sind.',
  ),
  (
    'Standort',
    'Dein Standort wird nur abgefragt, wenn du es auslöst. Gespeichert wird allein die Position eines Baums, '
        'den du erfasst. Den Aufnahmeort in Fotos entfernt die App vor dem Hochladen.',
  ),
  (
    'Anfragen zur Baumpflege',
    'Wenn du eine Anfrage stellst, speichern wir Postleitzahl, Beschreibung und deine Kontaktdaten und geben sie '
        'mit den Baumdaten an bis zu drei Baumpflegefirmen in deiner Nähe weiter. Das geschieht nur mit deiner Einwilligung. '
        'Du kannst sie über die Adresse im Impressum widerrufen.',
  ),
  (
    'Dienstleister',
    'Datenbank, Login und Fotospeicher: Supabase, Region [Region eintragen]. '
        'Kartenbilder lädt dein Gerät direkt vom Bundesamt für Kartographie und Geodäsie, das dabei deine IP-Adresse erhält. '
        'Auslieferung der App: [Hosting-Anbieter].',
  ),
  (
    'Konto löschen',
    'Im Profil kannst du dein Konto jederzeit löschen. E-Mail, Pseudonym, Feedback und Anfragen werden gelöscht. '
        'Bäume, Fotos und Bewertungen bleiben ohne Bezug zu dir erhalten.',
  ),
  (
    'Deine Rechte',
    'Auskunft, Berichtigung, Löschung, Einschränkung, Datenübertragbarkeit, Widerruf deiner Einwilligung '
        'und Beschwerde bei einer Aufsichtsbehörde.',
  ),
];

class LegalPage extends StatelessWidget {
  const LegalPage.imprint({super.key}) : title = 'Impressum', _sections = _imprint;
  const LegalPage.privacy({super.key}) : title = 'Datenschutz', _sections = _privacy;
  final String title;
  final List<(String, String)> _sections;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SelectionArea(
      child: PageBody(
        children: [
          for (final (heading, body) in _sections) ...[
            Text(heading, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(body),
            const SizedBox(height: 20),
          ],
        ],
      ),
    ),
  );
}
