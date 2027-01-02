import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../domain/validators.dart';
import '../l10n/l10n.dart';
import 'common.dart';

/// Lob und Kritik oder Fehlermeldung, wahlweise zu einem bestimmten Baum.
class FeedbackPage extends StatefulWidget {
  const FeedbackPage.feedback({super.key}) : isBug = false, tree = null;
  const FeedbackPage.bug({super.key, this.tree}) : isBug = true;
  final bool isBug;
  final Tree? tree;
  @override
  State<FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<FeedbackPage> {
  static const _appCategories = [
    'App funktioniert nicht richtig',
    'Karte oder GPS',
    'Anmeldung',
    'Sonstiges',
  ];
  static const _treeCategories = [
    'Falsche Baumart',
    'Falscher Standort',
    'Baum existiert nicht mehr',
    'Unpassendes Foto',
    'Sonstiges',
  ];

  final _form = GlobalKey<FormState>();
  final _message = TextEditingController();
  FeedbackKind _kind = FeedbackKind.praise;
  late final _categories = widget.tree == null ? _appCategories : _treeCategories;
  late String _category = _categories.first;

  @override
  void dispose() {
    _message.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    await AppScope.read(context).repository.sendFeedback(
      widget.isBug ? FeedbackKind.bug : _kind,
      _message.text,
      category: widget.isBug ? _category : null,
      treeId: widget.tree?.id,
    );
    if (!mounted) return;
    Navigator.pop(context, context.tr('Danke, deine Nachricht ist angekommen.'));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.isBug ? context.tr('Fehler melden') : context.tr('Feedback geben'),
      ),
    ),
    body: Form(
      key: _form,
      child: PageBody(
        children: [
          if (widget.tree != null) ...[
            Text(
              context.tr('Betrifft: {species}', {
                'species': context.tr(widget.tree!.species),
              }),
            ),
            const SizedBox(height: 16),
          ],
          if (widget.isBug)
            DropdownButtonFormField<String>(
              initialValue: _category,
              isExpanded: true,
              decoration: InputDecoration(labelText: context.tr('Art des Fehlers')),
              items: [
                for (final c in _categories)
                  DropdownMenuItem(value: c, child: Text(context.tr(c))),
              ],
              onChanged: (v) => _category = v!,
            )
          else
            SegmentedButton<FeedbackKind>(
              segments: [
                ButtonSegment(value: FeedbackKind.praise, label: Text(context.tr('Lob'))),
                ButtonSegment(
                  value: FeedbackKind.criticism,
                  label: Text(context.tr('Kritik')),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _message,
            maxLength: 1000,
            minLines: 4,
            maxLines: 8,
            validator: context.check(validateMessage),
            decoration: InputDecoration(
              labelText: widget.isBug
                  ? context.tr('Was ist passiert?')
                  : context.tr('Deine Nachricht'),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 8),
          SubmitButton(label: context.tr('Senden'), onSubmit: _send),
        ],
      ),
    ),
  );
}
