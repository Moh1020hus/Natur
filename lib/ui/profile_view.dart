import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../data/repository.dart';
import '../domain/format.dart';
import '../domain/validators.dart';
import 'common.dart';
import 'feedback_page.dart';
import 'legal_page.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _share(BuildContext context) async {
    const text =
        'Ich erfasse mit Kronendach die Bäume in unserer Nachbarschaft. Mach mit:';
    final message = kIsWeb ? '$text ${Uri.base.removeFragment()}' : text;
    try {
      await SharePlus.instance.share(
        ShareParams(text: message, title: 'Kronendach', mailToFallbackEnabled: false),
      );
    } on Object {
      // Viele Desktop-Browser können nicht teilen.
      await Clipboard.setData(ClipboardData(text: message));
      if (context.mounted) {
        showMessage(context, 'Einladung in die Zwischenablage kopiert');
      }
    }
  }

  Future<void> _signOut(BuildContext context) async {
    final state = AppScope.read(context);
    try {
      await state.repository.signOut();
      state.setUser(null);
    } on AppException catch (e) {
      if (context.mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    if (user == null) return const SizedBox.shrink();
    final stats = state.stats;
    final error = Theme.of(context).colorScheme.error;
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: PageBody(
        children: [
          Card.filled(
            margin: EdgeInsets.zero,
            child: ListTile(
              contentPadding: const EdgeInsets.all(16),
              leading: CircleAvatar(
                radius: 28,
                child: Text(user.pseudonym.characters.first.toUpperCase()),
              ),
              title: Text(user.pseudonym, style: Theme.of(context).textTheme.titleLarge),
              subtitle: Text(
                stats == null
                    ? ''
                    : '${countLabel(stats.trees, 'Baum', 'Bäume')} erfasst · '
                          '${countLabel(stats.ratings, 'Bewertung', 'Bewertungen')}',
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Andere sehen nur dein Pseudonym. Deine E-Mail-Adresse (${user.email}) bleibt privat.',
            ),
          ),
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: const Text('Pseudonym ändern'),
            onTap: () => _showForm(context, const _PseudonymForm()),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Kennwort ändern'),
            onTap: () => _showForm(context, const _PasswordForm()),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: const Text('App weiterempfehlen'),
            onTap: () => _share(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.thumbs_up_down_outlined),
            title: const Text('Feedback geben'),
            subtitle: const Text('Lob oder Kritik'),
            onTap: () => openForm(context, const FeedbackPage.feedback()),
          ),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: const Text('Fehler melden'),
            onTap: () => openForm(context, const FeedbackPage.bug()),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Datenschutz'),
            onTap: () => _open(context, const LegalPage.privacy()),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('Impressum'),
            onTap: () => _open(context, const LegalPage.imprint()),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: const Text('Lizenzen'),
            onTap: () => showLicensePage(context: context, applicationName: 'Kronendach'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Ausloggen'),
            onTap: () => _signOut(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: const Text('Konto löschen'),
            iconColor: error,
            textColor: error,
            onTap: () => _showForm(context, const _DeleteAccountForm()),
          ),
        ],
      ),
    );
  }
}

Future<void> _showForm(BuildContext context, Widget form) => showDialog<void>(
  context: context,
  builder: (_) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: form),
    ),
  ),
);

class _DialogLayout extends StatelessWidget {
  const _DialogLayout({
    required this.title,
    required this.action,
    required this.onSubmit,
    required this.children,
  });
  final String title;
  final String action;
  final Future<void> Function() onSubmit;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: 16,
    children: [
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
      ...children,
      SubmitButton(label: action, onSubmit: onSubmit),
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Abbrechen')),
    ],
  );
}

class _PseudonymForm extends StatefulWidget {
  const _PseudonymForm();
  @override
  State<_PseudonymForm> createState() => _PseudonymFormState();
}

class _PseudonymFormState extends State<_PseudonymForm> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: AppScope.read(context).user?.pseudonym);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final state = AppScope.read(context);
    state.setUser(await state.repository.changePseudonym(_name.text));
    state.loadTrees();
    if (!mounted) return;
    showMessage(context, 'Pseudonym gespeichert');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: _DialogLayout(
      title: 'Pseudonym ändern',
      action: 'Speichern',
      onSubmit: _submit,
      children: [
        TextFormField(
          controller: _name,
          validator: validatePseudonym,
          decoration: const InputDecoration(labelText: 'Neues Pseudonym'),
        ),
      ],
    ),
  );
}

class _PasswordForm extends StatefulWidget {
  const _PasswordForm();
  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _repeat = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await AppScope.read(context).repository.changePassword(_current.text, _next.text);
    if (!mounted) return;
    showMessage(context, 'Kennwort geändert');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: _DialogLayout(
      title: 'Kennwort ändern',
      action: 'Kennwort ändern',
      onSubmit: _submit,
      children: [
        TextFormField(
          controller: _current,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: const InputDecoration(labelText: 'Aktuelles Kennwort'),
          validator: (v) => (v ?? '').isEmpty ? 'Gib dein aktuelles Kennwort ein' : null,
        ),
        TextFormField(
          controller: _next,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: const InputDecoration(
            labelText: 'Neues Kennwort',
            helperText: 'Mindestens 8 Zeichen',
          ),
          validator: (v) =>
              validateNewPassword(v) ??
              (v == _current.text ? 'Muss sich vom aktuellen unterscheiden' : null),
        ),
        TextFormField(
          controller: _repeat,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: const InputDecoration(labelText: 'Neues Kennwort wiederholen'),
          validator: (v) => v == _next.text ? null : 'Stimmt nicht überein',
        ),
      ],
    ),
  );
}

class _DeleteAccountForm extends StatelessWidget {
  const _DeleteAccountForm();

  Future<void> _submit(BuildContext context) async {
    final state = AppScope.read(context);
    final navigator = Navigator.of(context);
    await state.repository.deleteAccount();
    navigator.pop();
    state.setUser(null);
  }

  @override
  Widget build(BuildContext context) => _DialogLayout(
    title: 'Konto löschen?',
    action: 'Endgültig löschen',
    onSubmit: () => _submit(context),
    children: const [
      Text(
        'E-Mail, Pseudonym, Feedback und Anfragen werden gelöscht. Deine Bäume, Fotos und Bewertungen '
        'bleiben ohne Bezug zu dir erhalten. Das lässt sich nicht rückgängig machen.',
      ),
    ],
  );
}
