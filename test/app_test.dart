import 'package:flutter_test/flutter_test.dart';
import 'package:kronendach/app_state.dart';
import 'package:kronendach/data/demo_repository.dart';
import 'package:kronendach/data/location.dart';
import 'package:kronendach/domain/models.dart';
import 'package:kronendach/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FixedLocation implements LocationService {
  @override
  Future<LocationFix> locate() async => const LocationFix(GeoPoint(51.34, 12.36), 5);
}

void main() {
  late AppState state;

  Future<void> start(WidgetTester tester, {String device = 'de'}) async {
    SharedPreferences.setMockInitialValues({});
    tester.platformDispatcher.localesTestValue = [Locale(device)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    tester.view.physicalSize = const Size(412, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    state = AppState(DemoRepository(), _FixedLocation());
    await tester.pumpWidget(KronendachApp(state: state));
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Registrierung verlangt die Einwilligung', (tester) async {
    await start(tester);
    await tester.tap(find.text('Registrieren'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('pseudonym')), 'Buchfink');
    await tester.enterText(find.byKey(const Key('email')), 'buchfink@example.de');
    await tester.enterText(find.byKey(const Key('password')), 'geheim123');
    await tester.tap(find.text('Konto erstellen'));
    await settle(tester);
    expect(find.text('Bitte stimme den Datenschutzhinweisen zu.'), findsOneWidget);
    expect(state.user, isNull);

    await tester.tap(find.byType(Checkbox));
    await tester.tap(find.text('Konto erstellen'));
    await settle(tester);
    expect(state.user?.pseudonym, 'Buchfink');
  });

  testWidgets('Login, Baum erfassen, in der Liste sehen', (tester) async {
    await start(tester);
    await tester.tap(find.text('Demo-Zugang ausfüllen'));
    await tester.tap(find.widgetWithText(FilledButton, 'Einloggen'));
    await settle(tester);
    expect(state.trees, hasLength(11));

    await tester.tap(find.text('Baum erfassen'));
    await settle(tester);
    final next = find.widgetWithText(FilledButton, 'Weiter');
    expect(tester.widget<FilledButton>(next).onPressed, isNull);
    await tester.tap(find.text('Standort prüfen'));
    await settle(tester);
    await tester.tap(next);
    await settle(tester);
    await tester.tap(find.text('Ohne Foto weiter'));
    await settle(tester);

    await tester.tap(find.byKey(const Key('species')));
    await settle(tester);
    await tester.tap(find.text('Robinie').last);
    await settle(tester);
    await tester.tap(find.text('Baum speichern'));
    await settle(tester);
    expect(find.text('Wähle einen Zustand aus.'), findsOneWidget);
    await tester.tap(find.text('Leicht geschädigt'));
    await tester.tap(find.text('Baum speichern'));
    await settle(tester);

    expect(find.text('Baum gespeichert'), findsOneWidget);
    await tester.tap(find.text('Liste'));
    await settle(tester);
    expect(find.text('Robinie'), findsOneWidget);
    expect(find.text('0 m'), findsOneWidget);
  });

  testWidgets('Baumpflege anfragen verlangt die Einwilligung', (tester) async {
    await start(tester);
    await tester.tap(find.text('Demo-Zugang ausfüllen'));
    await tester.tap(find.widgetWithText(FilledButton, 'Einloggen'));
    await settle(tester);
    await tester.tap(find.text('Liste'));
    await settle(tester);
    await tester.tap(find.text('Sandbirke'));
    await settle(tester);
    await tester.tap(find.text('Baumpflege anfragen'));
    await settle(tester);
    await tester.enterText(find.byKey(const Key('postcode')), '04109');
    await tester.enterText(find.byKey(const Key('problem')), 'Krone kahl');
    await tester.enterText(find.byKey(const Key('contact')), 'ich@example.de');
    await tester.tap(find.text('Anfrage senden'));
    await settle(tester);
    expect(find.textContaining('Ohne Einwilligung'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.tap(find.text('Anfrage senden'));
    await settle(tester);
    expect(find.text('Anfrage senden'), findsNothing);
    // Muss über dem Baum-Blatt liegen, nicht dahinter.
    expect(find.textContaining('Anfrage gesendet').hitTestable(), findsOneWidget);
  });

  testWidgets('folgt der Gerätesprache und lässt sich umschalten', (tester) async {
    await start(tester, device: 'fr');
    expect(find.text('Log in'), findsWidgets);
    await tester.enterText(find.byKey(const Key('email')), 'x@example.de');
    await tester.enterText(find.byKey(const Key('password')), 'falsch');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await settle(tester);
    expect(find.text('Email or password is wrong.'), findsOneWidget);

    await tester.tap(find.text('Deutsch'));
    await settle(tester);
    expect(find.text('E-Mail oder Kennwort stimmt nicht.'), findsOneWidget);
    expect(find.text('x@example.de'), findsOneWidget);
    final saved = await SharedPreferences.getInstance();
    expect(saved.getString('language'), 'de');
  });
}
