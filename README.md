# Kronendach

Bäume in der Nachbarschaft erfassen, fotografieren und ihren Zustand dokumentieren.
MVP als Web-App im Stil von Material 3, installierbar auf dem Startbildschirm.

**Demo:** https://moh1020hus.github.io/Natur/ (Beispieldaten, Login per Knopf „Demo-Zugang ausfüllen“)

## Funktionen

- Registrieren, Ein- und Ausloggen, Pseudonym und Kennwort ändern, Konto löschen
- Karte mit Bäumen in echter Kronengröße, farbig nach Schadstufe 0–4, dazu eine Liste nach Entfernung
- Baum erfassen in drei Schritten: GPS-Prüfung, Fotos, Angaben
- Bewertungen mit Mittelwert, weitere Fotos, Fehler in Einträgen melden
- Baumpflege anfragen: Formular mit Einwilligung, der Betreiber leitet Anfragen von Hand weiter
- Deutsch und Englisch: folgt der Gerätesprache, umschaltbar auf der Anmeldeseite und im Profil
- Feedback, Weiterempfehlen, Datenschutz, Impressum

Noch nicht enthalten: Swipe-Funktion, Benutzer-Matching, „Kennwort vergessen“, Verwaltungsoberfläche.

## Technik und laufende Kosten

| Teil | Dienst | Kosten zum Start |
|---|---|---|
| App | Flutter Web | – |
| Datenbank, Login, Fotos | Supabase Free (500 MB Datenbank, 1 GB Dateien, 50.000 aktive Nutzer im Monat) | 0 € |
| Hosting | Cloudflare Pages Free | 0 € |
| Demo-Hosting | GitHub Pages | 0 € |
| Karte | basemap.de (BKG), CC BY 4.0, nur Deutschland | 0 € |

- Supabase pausiert kostenlose Projekte nach einer Woche ohne Nutzung. Der Pro-Tarif ab 25 $ im Monat hebt das auf.
- 1 GB reicht grob für 3.000 bis 5.000 Fotos (auf 1200 px verkleinert).
- GitHub Pages erlaubt keine kommerziellen Dienste und keine Kennwörter. Dort liegt deshalb nur die Demo.

## Lokal starten

Benötigt Flutter 3.50.4.

```sh
flutter run -d chrome        # Demo mit Beispieldaten
```

Mit echtem Backend (benötigt Docker und die [Supabase CLI](https://supabase.com/docs/guides/local-development)):

```sh
supabase start               # legt das Schema aus supabase/migrations an
flutter run -d chrome --dart-define=SUPABASE_URL=http://127.0.0.1:54321 --dart-define=SUPABASE_KEY=<Publishable key>
```

## Tests

```sh
flutter test                                                          # Logik und Oberfläche
SUPABASE_TEST_KEY=<Publishable key> flutter test test/supabase_test.dart   # Backend und Zugriffsregeln
```

## Online stellen

**1. Supabase**

1. Auf supabase.com ein Projekt in einer EU-Region anlegen, zum Beispiel Frankfurt.
2. Schema einspielen: `supabase link --project-ref <Ref>` und `supabase db push`
   oder den Inhalt von `supabase/migrations/` im SQL-Editor ausführen.
3. Unter Authentication die Mindestlänge für Kennwörter auf 8 setzen.
4. Für einen ersten Test „Confirm email“ ausschalten. Der eingebaute Mailversand von Supabase erreicht nur
   Mitglieder des eigenen Teams. Vor dem echten Start einen eigenen SMTP-Dienst eintragen und
   die Bestätigung wieder einschalten.

**2. Cloudflare Pages**

1. Ein Pages-Projekt anlegen: `npx wrangler pages project create kronendach --production-branch=main`
2. Ein API-Token mit dem Recht „Cloudflare Pages: Edit“ erstellen.

**3. GitHub** (Settings → Secrets and variables → Actions)

| Art | Name | Wert |
|---|---|---|
| Variable | `SUPABASE_URL` | Projekt-URL |
| Variable | `SUPABASE_KEY` | Publishable key, niemals der Secret key |
| Variable | `CLOUDFLARE_ACCOUNT_ID` | Konto-ID |
| Variable | `CLOUDFLARE_PROJECT` | `kronendach` |
| Secret | `CLOUDFLARE_API_TOKEN` | das API-Token |

Danach veröffentlicht jeder Push auf `main` die App.

**Vor echten Nutzern:** Platzhalter in `lib/ui/legal_page.dart` ausfüllen und die Texte prüfen lassen.

## Anfragen zur Baumpflege bearbeiten

Im Supabase-Dashboard den SQL-Editor öffnen:

```sql
-- offene Anfragen mit Baumdaten und Fotos
select * from operator.care_requests where forwarded_at is null;

-- nach dem Weiterleiten (höchstens drei Firmen, so steht es in der Einwilligung)
update public.care_requests set forwarded_at = now(), forwarded_to = 'Firma A, Firma B' where id = '…';
```

Fotos liegen unter `<Projekt-URL>/storage/v1/object/public/tree-photos/<Pfad>`.

## Aufbau

- `lib/domain` Modelle und Prüfregeln
- `lib/data` Schnittstelle `Repository` mit zwei Umsetzungen: Demo und Supabase
- `lib/ui` Oberfläche, Farben in `theme.dart`, gezeichnete Pflanzen in `botanical.dart`, Bäume nach ihren Maßen in `tree_portrait.dart`
- `lib/l10n` Englische Texte. Deutsch steht direkt im Code, ein Test meldet fehlende Übersetzungen
- `supabase/migrations` Tabellen, Zugriffsregeln und Funktionen (PostgreSQL mit PostGIS)

Ein Spring-Boot-Backend lässt sich später als dritte Umsetzung von `Repository` anbinden.
