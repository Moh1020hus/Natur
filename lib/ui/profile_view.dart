import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../app_state.dart';
import '../data/repository.dart';
import '../domain/validators.dart';
import '../l10n/l10n.dart';
import 'botanical.dart';
import 'common.dart';
import 'feedback_page.dart';
import 'legal_page.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));

  Future<void> _share(BuildContext context) async {
    final text = context.tr(
      'Ich erfasse mit Kronendach die Bäume in unserer Nachbarschaft. Mach mit:',
    );
    final message = kIsWeb ? '$text ${Uri.base.removeFragment()}' : text;
    try {
      await SharePlus.instance.share(
        ShareParams(text: message, title: 'Kronendach', mailToFallbackEnabled: false),
      );
    } on Object {
      // Viele Desktop-Browser können nicht teilen.
      await Clipboard.setData(ClipboardData(text: message));
      if (context.mounted) {
        showMessage(context, context.tr('Einladung in die Zwischenablage kopiert'));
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
      appBar: AppBar(title: Text(context.tr('Profil'))),
      body: PageBody(
        bushes: false,
        children: [
          Card(
            elevation: 1,
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ColoredBox(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  child: const SizedBox(height: 148, child: Botanical.banner()),
                ),
                ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  leading: CircleAvatar(
                    radius: 28,
                    backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                    foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                    child: Text(
                      user.pseudonym.characters.first.toUpperCase(),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ),
                  title: Text(
                    user.pseudonym,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: Text(
                    stats == null
                        ? ''
                        : context.tr('{trees} erfasst, {ratings}', {
                            'trees': countLabel(
                              stats.trees,
                              context.tr('Baum'),
                              context.tr('Bäume'),
                            ),
                            'ratings': countLabel(
                              stats.ratings,
                              context.tr('Bewertung'),
                              context.tr('Bewertungen'),
                            ),
                          }),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              context.tr(
                'Andere sehen nur dein Pseudonym. Deine E-Mail-Adresse ({email}) bleibt privat.',
                {'email': user.email},
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.badge_outlined),
            title: Text(context.tr('Pseudonym ändern')),
            onTap: () => _showForm(context, const _PseudonymForm()),
          ),
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: Text(context.tr('Kennwort ändern')),
            onTap: () => _showForm(context, const _PasswordForm()),
          ),
          ListTile(
            leading: const Icon(Icons.translate),
            title: Text(context.tr('Sprache')),
            trailing: SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'de', label: Text('Deutsch')),
                ButtonSegment(value: 'en', label: Text('English')),
              ],
              selected: {context.language},
              onSelectionChanged: (s) => state.setLanguage(s.first),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.share_outlined),
            title: Text(context.tr('App weiterempfehlen')),
            onTap: () => _share(context),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.thumbs_up_down_outlined),
            title: Text(context.tr('Feedback geben')),
            subtitle: Text(context.tr('Lob oder Kritik')),
            onTap: () => openForm(context, const FeedbackPage.feedback()),
          ),
          ListTile(
            leading: const Icon(Icons.bug_report_outlined),
            title: Text(context.tr('Fehler melden')),
            onTap: () => openForm(context, const FeedbackPage.bug()),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(context.tr('Datenschutz')),
            onTap: () => _open(context, const LegalPage.privacy()),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(context.tr('Impressum')),
            onTap: () => _open(context, const LegalPage.imprint()),
          ),
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(context.tr('Lizenzen')),
            onTap: () => showLicensePage(context: context, applicationName: 'Kronendach'),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(context.tr('Ausloggen')),
            onTap: () => _signOut(context),
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(context.tr('Konto löschen')),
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
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(context.tr('Abbrechen')),
      ),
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
    showMessage(context, context.tr('Pseudonym gespeichert'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: _DialogLayout(
      title: context.tr('Pseudonym ändern'),
      action: context.tr('Speichern'),
      onSubmit: _submit,
      children: [
        TextFormField(
          controller: _name,
          validator: context.check(validatePseudonym),
          decoration: InputDecoration(labelText: context.tr('Neues Pseudonym')),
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
    showMessage(context, context.tr('Kennwort geändert'));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: _DialogLayout(
      title: context.tr('Kennwort ändern'),
      action: context.tr('Kennwort ändern'),
      onSubmit: _submit,
      children: [
        TextFormField(
          controller: _current,
          obscureText: true,
          autofillHints: const [AutofillHints.password],
          decoration: InputDecoration(labelText: context.tr('Aktuelles Kennwort')),
          validator: (v) =>
              (v ?? '').isEmpty ? context.tr('Gib dein aktuelles Kennwort ein') : null,
        ),
        TextFormField(
          controller: _next,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(
            labelText: context.tr('Neues Kennwort'),
            helperText: context.tr('Mindestens 8 Zeichen'),
          ),
          validator: (v) =>
              validateNewPassword(v) ??
              (v == _current.text
                  ? context.tr('Muss sich vom aktuellen unterscheiden')
                  : null),
        ),
        TextFormField(
          controller: _repeat,
          obscureText: true,
          autofillHints: const [AutofillHints.newPassword],
          decoration: InputDecoration(
            labelText: context.tr('Neues Kennwort wiederholen'),
          ),
          validator: (v) => v == _next.text ? null : context.tr('Stimmt nicht überein'),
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
    title: context.tr('Konto löschen?'),
    action: context.tr('Endgültig löschen'),
    onSubmit: () => _submit(context),
    children: [
      Text(
        context.tr(
          'E-Mail, Pseudonym, Feedback und Anfragen werden gelöscht. Deine Bäume, Fotos und Bewertungen bleiben ohne Bezug zu dir erhalten. Das lässt sich nicht rückgängig machen.',
        ),
      ),
    ],
  );
}
