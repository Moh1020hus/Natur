import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_state.dart';
import 'config.dart';
import 'data/demo_repository.dart';
import 'data/location.dart';
import 'data/repository.dart';
import 'data/supabase_repository.dart';
import 'ui/home_page.dart';
import 'ui/login_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Roboto',
    ], await rootBundle.loadString('assets/fonts/LICENSE.txt'));
    yield LicenseEntryWithLineBreaks([
      'Gabarito',
    ], await rootBundle.loadString('assets/fonts/Gabarito-OFL.txt'));
  });
  final Repository repository;
  if (Config.isDemo) {
    repository = DemoRepository();
  } else {
    final supabase = await Supabase.initialize(
      url: Config.supabaseUrl,
      publishableKey: Config.supabaseKey,
    );
    repository = SupabaseRepository(supabase.client);
  }
  final state = AppState(repository, const DeviceLocationService());
  await state.restoreLanguage();
  try {
    state.setUser(await repository.restoreSession());
  } on AppException {
    // Offline beim Start: Login zeigen, dort ist ein neuer Versuch möglich.
  }
  runApp(KronendachApp(state: state));
}

class KronendachApp extends StatelessWidget {
  const KronendachApp({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) => AppScope(
    state: state,
    child: ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'Kronendach',
        debugShowCheckedModeBanner: false,
        locale: state.language == null ? null : Locale(state.language!),
        // Englisch zuerst: gilt für alle Gerätesprachen außer Deutsch.
        supportedLocales: const [Locale('en'), Locale('de')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        home: const _Root(),
      ),
    ),
  );

  static final _lightTheme = buildTheme(Brightness.light);
  static final _darkTheme = buildTheme(Brightness.dark);
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) =>
      AppScope.of(context).user == null ? const LoginPage() : const HomePage();
}
