import 'package:material_ui/material_ui.dart';

import '../data/repository.dart';
import '../domain/models.dart';
import '../l10n/l10n.dart';
import 'botanical.dart';
import 'theme.dart';
import 'tree_portrait.dart';

void showMessage(BuildContext context, String message) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(context.tr(message))));

/// Öffnet eine Formularseite, die beim Absenden ihre Erfolgsmeldung zurückgibt.
/// Die Meldung erscheint dort, wo das Formular geöffnet wurde.
Future<void> openForm(BuildContext context, Widget page) async {
  final message = await Navigator.push(
    context,
    MaterialPageRoute<String>(builder: (_) => page),
  );
  if (message != null && context.mounted) showMessage(context, message);
}

class ErrorText extends StatelessWidget {
  const ErrorText(this.message, {super.key});
  final String? message;

  @override
  Widget build(BuildContext context) => message == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Semantics(
            liveRegion: true,
            child: Text(
              context.tr(message!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        );
}

/// Schadstufe als Auswahlliste, eine Zeile je Stufe mit Erklärung.
class ConditionPicker extends StatelessWidget {
  const ConditionPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.species = otherSpecies,
  });

  /// Bestimmt die Wuchsform der Vergleichsbilder.
  final String species;
  final Condition? value;
  final ValueChanged<Condition?> onChanged;

  @override
  Widget build(BuildContext context) => RadioGroup<Condition>(
    groupValue: value,
    onChanged: onChanged,
    child: Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final c in Condition.values)
            RadioListTile<Condition>(
              value: c,
              title: Text(context.tr(c.label)),
              subtitle: Text(context.tr(c.description)),
              contentPadding: const EdgeInsets.fromLTRB(4, 4, 12, 4),
              secondary: TreeTile(
                size: 56,
                child: TreePortrait(
                  species: species,
                  crownDiameterM: 16,
                  trunkGirthCm: 160,
                  condition: c,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

/// Knopf, der während der Aktion gesperrt ist und Fehler darüber anzeigt.
class SubmitButton extends StatefulWidget {
  const SubmitButton({super.key, required this.label, required this.onSubmit});
  final String label;

  /// Wirft [AppException], wenn die Aktion scheitert.
  final Future<void> Function() onSubmit;

  @override
  State<SubmitButton> createState() => _SubmitButtonState();
}

class _SubmitButtonState extends State<SubmitButton> {
  bool _busy = false;
  String? _error;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSubmit();
    } on AppException catch (e) {
      _error = e.message;
    } finally {
      _busy = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: [
      ErrorText(_error),
      FilledButton(
        style: primaryActionStyle(context),
        onPressed: _busy ? null : _run,
        child: _busy
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(widget.label),
      ),
    ],
  );
}

/// Seiteninhalt mit begrenzter Textbreite auf Formularen über einem Streifen Büsche.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.bushes = true});
  final bool bushes;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      if (bushes)
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 110,
          child: Botanical.bushes(),
        ),
      Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
            children: children,
          ),
        ),
      ),
    ],
  );
}

/// Pflicht-Einwilligung innerhalb eines [Form], anfangs nicht angekreuzt.
class ConsentField extends FormField<bool> {
  ConsentField({super.key, required String text, required String errorText})
    : super(
        initialValue: false,
        validator: (value) => value! ? null : errorText,
        builder: (field) => CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: field.value,
          onChanged: field.didChange,
          title: Text(text),
          subtitle: field.errorText == null
              ? null
              : Text(
                  field.errorText!,
                  style: TextStyle(color: Theme.of(field.context).colorScheme.error),
                ),
        ),
      );
}
