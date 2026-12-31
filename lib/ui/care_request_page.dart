import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../domain/validators.dart';
import 'common.dart';

/// Anfrage an Baumpflegefirmen. Der Betreiber leitet sie von Hand weiter.
class CareRequestPage extends StatefulWidget {
  const CareRequestPage({super.key, required this.tree});
  final Tree tree;
  @override
  State<CareRequestPage> createState() => _CareRequestPageState();
}

class _CareRequestPageState extends State<CareRequestPage> {
  final _form = GlobalKey<FormState>();
  final _postcode = TextEditingController();
  final _problem = TextEditingController();
  final _contact = TextEditingController();

  @override
  void dispose() {
    _postcode.dispose();
    _problem.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    await AppScope.read(context).repository.sendCareRequest(
      treeId: widget.tree.id,
      postcode: _postcode.text.trim(),
      problem: _problem.text.trim(),
      contact: _contact.text.trim(),
    );
    if (!mounted) return;
    Navigator.pop(
      context,
      'Anfrage gesendet. Wir geben sie an Firmen in deiner Nähe weiter.',
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Baumpflege anfragen')),
    body: Form(
      key: _form,
      child: PageBody(
        children: [
          Text(
            '${widget.tree.species}: Standort, Maße und Fotos dieses Baums werden mitgeschickt. '
            'Die Anfrage ist kostenlos und unverbindlich.',
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('postcode'),
            controller: _postcode,
            keyboardType: TextInputType.number,
            maxLength: 5,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autofillHints: const [AutofillHints.postalCode],
            validator: validatePostcode,
            decoration: const InputDecoration(labelText: 'Postleitzahl', counterText: ''),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('problem'),
            controller: _problem,
            maxLength: 1000,
            minLines: 3,
            maxLines: 8,
            validator: validateMessage,
            decoration: const InputDecoration(
              labelText: 'Was ist mit dem Baum?',
              hintText: 'z. B. Ein großer Ast hängt über dem Gehweg',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 16),
          TextFormField(
            key: const Key('contact'),
            controller: _contact,
            maxLength: 120,
            validator: validateContact,
            decoration: const InputDecoration(
              labelText: 'Telefon oder E-Mail',
              helperText: 'Damit die Firma dich erreicht',
              counterText: '',
            ),
          ),
          const SizedBox(height: 8),
          ConsentField(
            text:
                'Ich willige ein, dass diese Angaben an bis zu drei Baumpflegefirmen in meiner Nähe '
                'weitergegeben werden, damit sie mich zu dieser Anfrage kontaktieren. '
                'Ich kann das jederzeit widerrufen.',
            errorText: 'Ohne Einwilligung können wir die Anfrage nicht weitergeben.',
          ),
          const SizedBox(height: 16),
          SubmitButton(label: 'Anfrage senden', onSubmit: _send),
        ],
      ),
    ),
  );
}
