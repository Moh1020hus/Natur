import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../config.dart';
import '../data/location.dart';
import '../data/repository.dart';
import '../domain/models.dart';
import '../domain/validators.dart';
import '../l10n/l10n.dart';
import 'botanical.dart';
import 'common.dart';
import 'photo_button.dart';
import 'theme.dart';
import 'tree_portrait.dart';

class AddTreeResult {
  const AddTreeResult(this.position, this.failedPhotos);
  final GeoPoint position;
  final int failedPhotos;
}

/// Drei Schritte: Standort, Foto, Angaben.
class AddTreePage extends StatefulWidget {
  const AddTreePage({super.key});
  @override
  State<AddTreePage> createState() => _AddTreePageState();
}

class _AddTreePageState extends State<AddTreePage> {
  static const _titles = ['Standort', 'Foto', 'Angaben'];

  int _step = 0;
  LocationFix? _fix;
  bool _locating = false;
  String? _locationError;

  final _photos = <Uint8List>[];

  final _form = GlobalKey<FormState>();
  final _other = TextEditingController();
  final _girth = TextEditingController();
  final _crown = TextEditingController();
  final _comment = TextEditingController();
  String? _species;
  Condition? _condition;

  @override
  void dispose() {
    _other.dispose();
    _girth.dispose();
    _crown.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      _fix = await AppScope.read(context).locate();
    } on AppException catch (e) {
      _fix = null;
      _locationError = e.message;
    }
    _locating = false;
    if (mounted) setState(() {});
  }

  void _simulate() {
    final random = math.Random();
    final fix = LocationFix(
      GeoPoint(
        Config.startLat + (random.nextDouble() - 0.5) * 0.0016,
        Config.startLon + (random.nextDouble() - 0.5) * 0.0026,
      ),
      8,
      simulated: true,
    );
    AppScope.read(context).setFix(fix);
    setState(() {
      _fix = fix;
      _locationError = null;
    });
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_condition == null) throw const AppException('Wähle einen Zustand aus.');
    final repository = AppScope.read(context).repository;
    final position = _fix!.position;
    final id = await repository.createTree(
      NewTree(
        species: _species == otherSpecies ? _other.text.trim() : _species!,
        position: position,
        crownDiameterM: int.tryParse(_crown.text.trim()),
        trunkGirthCm: int.tryParse(_girth.text.trim()),
        condition: _condition!,
        comment: _comment.text,
      ),
    );
    // Der Baum ist gespeichert. Ein Fotofehler darf ihn nicht doppelt anlegen lassen.
    var failed = 0;
    for (final photo in _photos) {
      try {
        await repository.addPhoto(id, photo);
      } on AppException {
        failed++;
      }
    }
    if (mounted) Navigator.pop(context, AddTreeResult(position, failed));
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) setState(() => _step--);
    },
    child: Scaffold(
      appBar: AppBar(
        leading: CloseButton(onPressed: () => Navigator.pop(context)),
        title: Text(context.tr('Baum erfassen')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / _titles.length,
            semanticsLabel: context.tr('Schritt {n} von {total}', {
              'n': _step + 1,
              'total': _titles.length,
            }),
          ),
        ),
      ),
      body: PageBody(
        key: ValueKey(_step),
        children: [
          Text(
            context.tr('Schritt {n} von {total}: {title}', {
              'n': _step + 1,
              'total': _titles.length,
              'title': context.tr(_titles[_step]),
            }),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          ...switch (_step) {
            0 => _locationStep(),
            1 => _photoStep(),
            _ => _detailsStep(),
          },
          if (_step > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TextButton(
                onPressed: () => setState(() => _step--),
                child: Text(context.tr('Zurück')),
              ),
            ),
        ],
      ),
    ),
  );

  List<Widget> _locationStep() {
    final fix = _fix;
    final (icon, title) = switch ((_locating, fix)) {
      (true, _) => (Icons.gps_not_fixed, context.tr('Standort wird ermittelt …')),
      (_, null) => (Icons.gps_off, context.tr('Noch kein Standort')),
      (_, LocationFix(simulated: true)) => (
        Icons.gps_fixed,
        context.tr('Simulierter Standort'),
      ),
      (_, LocationFix(isWeak: true)) => (
        Icons.gps_not_fixed,
        context.tr('Standort ungenau'),
      ),
      _ => (Icons.gps_fixed, context.tr('Standort gefunden')),
    };
    return [
      Card.filled(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(
                context.tr('Stell dich direkt an den Stamm'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(
                context.tr(
                  'Dein aktueller Standort wird als Position des Baums gespeichert.',
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Row(
                  spacing: 8,
                  children: [
                    Icon(icon),
                    Expanded(
                      child: Text(title, style: Theme.of(context).textTheme.titleSmall),
                    ),
                  ],
                ),
              ),
              if (fix != null)
                Text(
                  '${context.coordinates(fix.position)} (± ${fix.accuracyM.round()} m)',
                ),
              if (fix != null && fix.isWeak)
                Text(
                  context.tr(
                    'Über 30 m Abweichung: Der Baum könnte falsch auf der Karte landen. Warte kurz und prüfe erneut.',
                  ),
                ),
              ErrorText(_locationError),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      // Nur der nächste sinnvolle Schritt ist hervorgehoben.
      if (fix == null)
        FilledButton(
          style: primaryActionStyle(context),
          onPressed: _locating ? null : _locate,
          child: Text(context.tr('Standort prüfen')),
        ),
      if (fix != null)
        FilledButton(
          style: primaryActionStyle(context),
          onPressed: _locating ? null : () => setState(() => _step = 1),
          child: Text(context.tr('Weiter')),
        ),
      const SizedBox(height: 4),
      if (fix != null)
        TextButton(
          onPressed: _locating ? null : _locate,
          child: Text(context.tr('Erneut prüfen')),
        ),
      if (AppScope.of(context).repository.isDemo)
        TextButton(
          onPressed: _locating ? null : _simulate,
          child: Text(context.tr('Standort simulieren (Demo)')),
        ),
    ];
  }

  List<Widget> _photoStep() => [
    Text(
      context.tr(
        'Ganzer Baum oder Stamm mit Schäden, bis zu 3 Fotos. Bitte keine Personen fotografieren.',
      ),
    ),
    const SizedBox(height: 16),
    if (_photos.isNotEmpty)
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          spacing: 8,
          children: [
            for (var i = 0; i < maxPhotosPerEntry; i++)
              Expanded(
                child: i >= _photos.length
                    ? const SizedBox.shrink()
                    : AspectRatio(
                        aspectRatio: 1,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.memory(
                                _photos[i],
                                fit: BoxFit.cover,
                                semanticLabel: context.tr('Foto {n}', {'n': i + 1}),
                              ),
                            ),
                            Align(
                              alignment: Alignment.topRight,
                              child: IconButton.filledTonal(
                                tooltip: context.tr('Foto {n} entfernen', {'n': i + 1}),
                                onPressed: () => setState(() => _photos.removeAt(i)),
                                icon: const Icon(Icons.close),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
          ],
        ),
      ),
    if (_photos.length < maxPhotosPerEntry)
      PhotoButton(onPhoto: (photo) async => setState(() => _photos.add(photo))),
    const SizedBox(height: 8),
    FilledButton(
      style: primaryActionStyle(context),
      onPressed: () => setState(() => _step = 2),
      child: Text(
        _photos.isEmpty ? context.tr('Ohne Foto weiter') : context.tr('Weiter'),
      ),
    ),
  ];

  /// Der Baum wächst mit, während die Angaben eingetragen werden.
  Widget _preview() => Container(
    height: 168,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(28),
    ),
    child: Stack(
      children: [
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 36,
          child: Botanical.bushes(),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: ListenableBuilder(
            listenable: Listenable.merge([_crown, _girth]),
            builder: (_, _) => TreePortrait(
              species: _species ?? otherSpecies,
              crownDiameterM: int.tryParse(_crown.text.trim()) ?? 8,
              trunkGirthCm: int.tryParse(_girth.text.trim()),
              condition: _condition,
            ),
          ),
        ),
      ],
    ),
  );

  List<Widget> _detailsStep() => [
    Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          _preview(),
          DropdownButtonFormField<String>(
            key: const Key('species'),
            initialValue: _species,
            isExpanded: true,
            decoration: InputDecoration(labelText: context.tr('Baumart')),
            items: [
              for (final s in speciesOptions)
                DropdownMenuItem(value: s, child: Text(context.tr(s))),
            ],
            onChanged: (v) => setState(() => _species = v),
            validator: (v) => v == null ? context.tr('Wähle eine Baumart aus') : null,
          ),
          if (_species == otherSpecies)
            TextFormField(
              controller: _other,
              maxLength: 40,
              decoration: InputDecoration(labelText: context.tr('Welche Art?')),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? context.tr('Gib die Baumart ein') : null,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _girth,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('Stammumfang'),
                    suffixText: 'cm',
                    helperText: context.tr('In 1,3 m Höhe, optional'),
                    helperMaxLines: 2,
                  ),
                  validator: context.check(
                    (v) => validateOptionalInt(v, min: 5, max: 1500),
                  ),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: _crown,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: context.tr('Krone'),
                    suffixText: 'm',
                    helperText: context.tr('Durchmesser, geschätzt, optional'),
                    helperMaxLines: 2,
                  ),
                  validator: context.check(
                    (v) => validateOptionalInt(v, min: 1, max: 40),
                  ),
                ),
              ),
            ],
          ),
          Text(context.tr('Zustand'), style: Theme.of(context).textTheme.titleMedium),
          ConditionPicker(
            species: _species ?? otherSpecies,
            value: _condition,
            onChanged: (v) => setState(() => _condition = v),
          ),
          TextFormField(
            controller: _comment,
            maxLength: 400,
            maxLines: 3,
            decoration: InputDecoration(labelText: context.tr('Beobachtung (optional)')),
          ),
          SubmitButton(label: context.tr('Baum speichern'), onSubmit: _save),
        ],
      ),
    ),
  ];
}
