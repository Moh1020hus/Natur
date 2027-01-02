import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/demo_repository.dart';
import '../domain/validators.dart';
import '../l10n/l10n.dart';
import 'botanical.dart';
import 'common.dart';
import 'legal_page.dart';
import 'theme.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _pseudonym = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _hidePassword = true;

  @override
  void dispose() {
    _pseudonym.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    if (!_register) {
      final user = await state.repository.signIn(_email.text, _password.text);
      TextInput.finishAutofillContext();
      state.setUser(user);
      return;
    }
    final user = await state.repository.signUp(
      _pseudonym.text,
      _email.text,
      _password.text,
    );
    TextInput.finishAutofillContext();
    if (user != null) return state.setUser(user);
    if (!mounted) return;
    setState(() => _register = false);
    showMessage(
      context,
      context.tr('Fast fertig: Bestätige deine E-Mail-Adresse und logge dich ein.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final wide = size.width >= 840;
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Botanical.scene(
            horizon: wide ? size.height * 0.72 : 262,
            treeX: wide ? 0.27 : 0.3,
          ),
          SafeArea(
            child: wide
                ? Align(
                    alignment: const Alignment(0.6, 0),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: _card(context),
                    ),
                  )
                // Auf dem Handy scrollt die Kopfzeile mit, damit sie antippbar bleibt.
                : SingleChildScrollView(
                    padding: const EdgeInsets.only(bottom: 40),
                    child: Column(
                      children: [
                        const SizedBox(
                          height: 236,
                          child: Align(alignment: Alignment.topCenter, child: _Header()),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _card(context),
                        ),
                      ],
                    ),
                  ),
          ),
          if (wide)
            const SafeArea(
              child: Align(alignment: Alignment.topCenter, child: _Header()),
            ),
        ],
      ),
    );
  }

  Widget _card(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isDemo = AppScope.of(context).repository.isDemo;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Card(
        elevation: 3,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.tr('Lerne die Bäume vor deiner Tür kennen'),
                    style: text.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr(
                      'Erfasse sie auf der Karte, fotografiere sie und halte fest, wie es ihnen geht.',
                    ),
                    style: text.bodyLarge,
                  ),
                  const SizedBox(height: 24),
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(value: false, label: Text(context.tr('Einloggen'))),
                      ButtonSegment(value: true, label: Text(context.tr('Registrieren'))),
                    ],
                    selected: {_register},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => _register = s.first),
                  ),
                  const SizedBox(height: 20),
                  if (_register) ...[
                    TextFormField(
                      key: const Key('pseudonym'),
                      controller: _pseudonym,
                      validator: context.check(validatePseudonym),
                      autofillHints: const [AutofillHints.newUsername],
                      decoration: InputDecoration(
                        labelText: context.tr('Pseudonym'),
                        helperText: context.tr(
                          'Nur dein Pseudonym ist für andere sichtbar.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    key: const Key('email'),
                    controller: _email,
                    validator: context.check(validateEmail),
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    decoration: InputDecoration(labelText: context.tr('E-Mail')),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('password'),
                    controller: _password,
                    validator: _register
                        ? context.check(validateNewPassword)
                        : (v) => (v ?? '').isEmpty
                              ? context.tr('Gib dein Kennwort ein')
                              : null,
                    obscureText: _hidePassword,
                    autofillHints: [
                      _register ? AutofillHints.newPassword : AutofillHints.password,
                    ],
                    decoration: InputDecoration(
                      labelText: context.tr('Kennwort'),
                      helperText: _register ? context.tr('Mindestens 8 Zeichen') : null,
                      suffixIcon: IconButton(
                        tooltip: _hidePassword
                            ? context.tr('Kennwort anzeigen')
                            : context.tr('Kennwort verbergen'),
                        icon: Icon(
                          _hidePassword ? Icons.visibility : Icons.visibility_off,
                        ),
                        onPressed: () => setState(() => _hidePassword = !_hidePassword),
                      ),
                    ),
                  ),
                  if (_register) ...[
                    const SizedBox(height: 8),
                    ConsentField(
                      text: context.tr(
                        'Ich habe die Datenschutzhinweise gelesen und stimme der Verarbeitung meiner Daten zu.',
                      ),
                      errorText: context.tr('Bitte stimme den Datenschutzhinweisen zu.'),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SubmitButton(
                    key: ValueKey(_register),
                    label: _register
                        ? context.tr('Konto erstellen')
                        : context.tr('Einloggen'),
                    onSubmit: _submit,
                  ),
                  if (isDemo && !_register) ...[
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: () {
                        _email.text = demoEmail;
                        _password.text = demoPassword;
                      },
                      child: Text(context.tr('Demo-Zugang ausfüllen')),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(
                        'Demo mit Beispieldaten. Nach dem Neuladen ist alles zurückgesetzt.',
                      ),
                      style: text.bodySmall,
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 16),
                  const Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      _LegalButton(LegalPage.privacy()),
                      _LegalButton(LegalPage.imprint()),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Wortmarke links, Sprachwechsel rechts auf dem dunklen Kronendach.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
    child: Row(
      children: [
        const Expanded(child: BrandMark()),
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: Palette.mist),
          onPressed: () =>
              AppScope.read(context).setLanguage(context.isEnglish ? 'de' : 'en'),
          icon: const Icon(Icons.translate),
          label: Text(context.isEnglish ? 'Deutsch' : 'English'),
        ),
      ],
    ),
  );
}

class _LegalButton extends StatelessWidget {
  const _LegalButton(this.page);
  final LegalPage page;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page)),
    child: Text(context.tr(page.title)),
  );
}
