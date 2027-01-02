import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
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
    'E-Mail-Adresse, gehashtes Kennwort und Pseudonym für dein Konto. '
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

const _imprintEnglish = [
  (
    'Information under § 5 DDG (German law)',
    '[Name des Anbieters]\n[Straße und Hausnummer]\n[PLZ Ort]',
  ),
  ('Contact', 'Email: [kontakt@…]'),
  ('Responsible for the content', '[Name, Anschrift]'),
];

const _privacyEnglish = [
  ('Controller', '[Name und Kontakt, siehe Impressum]'),
  (
    'What we store',
    'Your email address, password (stored hashed) and username for your account. '
        'The trees you add with their location, photos and ratings, and your feedback.',
  ),
  (
    'What others see',
    'Only your username and your contributions. Your email address stays private. '
        'Photos can be opened by anyone who has their link. Please make sure no people are visible.',
  ),
  (
    'Location',
    'Your location is only read when you ask for it. We only store the position of a tree you add. '
        'The app removes the location from photos before uploading them.',
  ),
  (
    'Requests to tree-care firms',
    'When you send a request, we store your postcode, description and contact details and pass them on, '
        'with the tree data, to up to three tree-care firms near you. This only happens with your consent. '
        'You can withdraw it using the address in the legal notice.',
  ),
  (
    'Service providers',
    'Database, login and photo storage: Supabase, region [Region eintragen]. '
        'Your device loads map images directly from the German Federal Agency for Cartography and Geodesy, '
        'which receives your IP address. App hosting: [Hosting-Anbieter].',
  ),
  (
    'Deleting your account',
    'You can delete your account at any time in your profile. Your email, username, feedback and requests are deleted. '
        'Trees, photos and ratings stay, with no link to you.',
  ),
  (
    'Your rights',
    'Access, rectification, erasure, restriction, data portability, withdrawal of consent '
        'and complaint to a supervisory authority.',
  ),
];

class LegalPage extends StatelessWidget {
  const LegalPage.imprint({super.key})
    : title = 'Impressum',
      _german = _imprint,
      _english = _imprintEnglish;
  const LegalPage.privacy({super.key})
    : title = 'Datenschutz',
      _german = _privacy,
      _english = _privacyEnglish;
  final String title;
  final List<(String, String)> _german;
  final List<(String, String)> _english;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr(title))),
    body: SelectionArea(
      child: PageBody(
        bushes: false,
        children: [
          for (final (heading, body) in context.isEnglish ? _english : _german) ...[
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
