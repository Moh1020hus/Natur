import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/demo_repository.dart';
import '../domain/models.dart';
import '../domain/validators.dart';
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
  bool _consent = false;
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
      'Fast fertig: Bestätige deine E-Mail-Adresse und logge dich ein.',
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isDemo = AppScope.of(context).repository.isDemo;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _form,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _Crowns(),
                      const SizedBox(height: 16),
                      Text('Kronendach', style: text.displaySmall),
                      const SizedBox(height: 8),
                      Text(
                        'Bäume in deiner Nachbarschaft erfassen, fotografieren und ihren Zustand dokumentieren.',
                        style: text.bodyLarge,
                      ),
                      const SizedBox(height: 24),
                      SegmentedButton<bool>(
                        segments: const [
                          ButtonSegment(value: false, label: Text('Einloggen')),
                          ButtonSegment(value: true, label: Text('Registrieren')),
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
                          validator: validatePseudonym,
                          autofillHints: const [AutofillHints.newUsername],
                          decoration: const InputDecoration(
                            labelText: 'Pseudonym',
                            helperText: 'Nur dein Pseudonym ist für andere sichtbar.',
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        key: const Key('email'),
                        controller: _email,
                        validator: validateEmail,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(labelText: 'E-Mail'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('password'),
                        controller: _password,
                        validator: _register
                            ? validateNewPassword
                            : (v) => (v ?? '').isEmpty ? 'Gib dein Kennwort ein' : null,
                        obscureText: _hidePassword,
                        autofillHints: [
                          _register ? AutofillHints.newPassword : AutofillHints.password,
                        ],
                        decoration: InputDecoration(
                          labelText: 'Kennwort',
                          helperText: _register ? 'Mindestens 8 Zeichen' : null,
                          suffixIcon: IconButton(
                            tooltip: _hidePassword
                                ? 'Kennwort anzeigen'
                                : 'Kennwort verbergen',
                            icon: Icon(
                              _hidePassword ? Icons.visibility : Icons.visibility_off,
                            ),
                            onPressed: () =>
                                setState(() => _hidePassword = !_hidePassword),
                          ),
                        ),
                      ),
                      if (_register) ...[
                        const SizedBox(height: 8),
                        FormField<bool>(
                          validator: (_) => _consent
                              ? null
                              : 'Bitte stimme den Datenschutzhinweisen zu.',
                          builder: (field) => CheckboxListTile(
                            key: const Key('consent'),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            value: _consent,
                            onChanged: (v) => setState(() => _consent = v ?? false),
                            title: const Text(
                              'Ich habe die Datenschutzhinweise gelesen und stimme der Verarbeitung meiner Daten zu.',
                            ),
                            subtitle: field.errorText == null
                                ? null
                                : Text(
                                    field.errorText!,
                                    style: TextStyle(
                                      color: Theme.of(context).colorScheme.error,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SubmitButton(
                        key: ValueKey(_register),
                        label: _register ? 'Konto erstellen' : 'Einloggen',
                        onSubmit: _submit,
                      ),
                      if (isDemo && !_register) ...[
                        const SizedBox(height: 8),
                        FilledButton.tonal(
                          onPressed: () {
                            _email.text = demoEmail;
                            _password.text = demoPassword;
                          },
                          child: const Text('Demo-Zugang ausfüllen'),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Demo mit Beispieldaten. Nach dem Neuladen ist alles zurückgesetzt.',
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
        ),
      ),
    );
  }
}

class _LegalButton extends StatelessWidget {
  const _LegalButton(this.page);
  final LegalPage page;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () =>
        Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page)),
    child: Text(page.title),
  );
}

/// Baumkronen von oben, wie auf der Karte.
class _Crowns extends StatelessWidget {
  const _Crowns();

  static const _circles = [
    (70.0, 95.0, 46.0, Condition.vital),
    (140.0, 70.0, 34.0, Condition.light),
    (190.0, 110.0, 40.0, Condition.vital),
    (250.0, 78.0, 28.0, Condition.medium),
    (300.0, 105.0, 44.0, Condition.light),
    (118.0, 128.0, 22.0, Condition.severe),
    (350.0, 70.0, 24.0, Condition.vital),
  ];

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 400 / 155,
      child: FittedBox(
        child: SizedBox(
          width: 400,
          height: 155,
          child: Stack(
            children: [
              for (final (x, y, r, condition) in _circles)
                Positioned(
                  left: x - r,
                  top: y - r,
                  width: 2 * r,
                  height: 2 * r,
                  child: CrownCircle(color: conditionColor(context, condition)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Halbtransparente Krone mit Stamm in der Mitte.
class CrownCircle extends StatelessWidget {
  const CrownCircle({super.key, required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.55),
      border: Border.all(color: color, width: 2),
    ),
    child: Center(
      child: Container(
        width: 5,
        height: 5,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.black87),
      ),
    ),
  );
}
