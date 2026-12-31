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
    child: MaterialApp(
      title: 'Kronendach',
      debugShowCheckedModeBanner: false,
      locale: const Locale('de'),
      supportedLocales: const [Locale('de')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      home: const _Root(),
    ),
  );
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) =>
      AppScope.of(context).user == null ? const LoginPage() : const HomePage();
}
