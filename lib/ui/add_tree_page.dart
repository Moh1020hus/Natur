import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../config.dart';
import '../data/location.dart';
import '../data/repository.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import '../domain/validators.dart';
import 'common.dart';
import 'photo_button.dart';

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
        title: const Text('Baum erfassen'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4),
          child: LinearProgressIndicator(
            value: (_step + 1) / _titles.length,
            semanticsLabel: 'Schritt ${_step + 1} von ${_titles.length}',
          ),
        ),
      ),
      body: PageBody(
        key: ValueKey(_step),
        children: [
          Text(
            'Schritt ${_step + 1} von ${_titles.length}: ${_titles[_step]}',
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
                child: const Text('Zurück'),
              ),
            ),
        ],
      ),
    ),
  );

  List<Widget> _locationStep() {
    final fix = _fix;
    final (icon, title) = switch ((_locating, fix)) {
      (true, _) => (Icons.gps_not_fixed, 'Standort wird ermittelt …'),
      (_, null) => (Icons.gps_off, 'Noch kein Standort'),
      (_, LocationFix(simulated: true)) => (Icons.gps_fixed, 'Simulierter Standort'),
      (_, LocationFix(isWeak: true)) => (Icons.gps_not_fixed, 'Standort ungenau'),
      _ => (Icons.gps_fixed, 'Standort gefunden'),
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
                'Stell dich direkt an den Stamm',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const Text(
                'Dein aktueller Standort wird als Position des Baums gespeichert.',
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
                  '${formatCoordinate(fix.position.lat)} N, ${formatCoordinate(fix.position.lon)} O · '
                  '± ${fix.accuracyM.round()} m',
                ),
              if (fix != null && fix.isWeak)
                const Text(
                  'Über 30 m Abweichung: Der Baum könnte falsch auf der Karte landen. Warte kurz und prüfe erneut.',
                ),
              ErrorText(_locationError),
            ],
          ),
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.tonal(
        onPressed: _locating ? null : _locate,
        child: Text(fix == null ? 'Standort prüfen' : 'Erneut prüfen'),
      ),
      if (AppScope.of(context).repository.isDemo) ...[
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _locating ? null : _simulate,
          child: const Text('Standort simulieren (Demo)'),
        ),
      ],
      const SizedBox(height: 8),
      FilledButton(
        onPressed: fix == null || _locating ? null : () => setState(() => _step = 1),
        child: const Text('Weiter'),
      ),
    ];
  }

  List<Widget> _photoStep() => [
    const Text(
      'Ganzer Baum oder Stamm mit Schäden, bis zu $maxPhotosPerEntry Fotos. Bitte keine Personen fotografieren.',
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
                                semanticLabel: 'Foto ${i + 1}',
                              ),
                            ),
                            Align(
                              alignment: Alignment.topRight,
                              child: IconButton.filledTonal(
                                tooltip: 'Foto ${i + 1} entfernen',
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
      onPressed: () => setState(() => _step = 2),
      child: Text(_photos.isEmpty ? 'Ohne Foto weiter' : 'Weiter'),
    ),
  ];

  List<Widget> _detailsStep() => [
    Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          DropdownButtonFormField<String>(
            key: const Key('species'),
            initialValue: _species,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Baumart'),
            items: [
              for (final s in speciesOptions) DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: (v) => setState(() => _species = v),
            validator: (v) => v == null ? 'Wähle eine Baumart aus' : null,
          ),
          if (_species == otherSpecies)
            TextFormField(
              controller: _other,
              maxLength: 40,
              decoration: const InputDecoration(labelText: 'Welche Art?'),
              validator: (v) =>
                  (v ?? '').trim().length < 2 ? 'Gib die Baumart ein' : null,
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _girth,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Stammumfang',
                    suffixText: 'cm',
                    helperText: 'In 1,3 m Höhe, optional',
                    helperMaxLines: 2,
                  ),
                  validator: (v) => validateOptionalInt(v, min: 5, max: 1500),
                ),
              ),
              Expanded(
                child: TextFormField(
                  controller: _crown,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Krone',
                    suffixText: 'm',
                    helperText: 'Durchmesser, geschätzt, optional',
                    helperMaxLines: 2,
                  ),
                  validator: (v) => validateOptionalInt(v, min: 1, max: 40),
                ),
              ),
            ],
          ),
          Text('Zustand', style: Theme.of(context).textTheme.titleMedium),
          ConditionPicker(
            value: _condition,
            onChanged: (v) => setState(() => _condition = v),
          ),
          TextFormField(
            controller: _comment,
            maxLength: 400,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Beobachtung (optional)'),
          ),
          SubmitButton(label: 'Baum speichern', onSubmit: _save),
        ],
      ),
    ),
  ];
}
