import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/repository.dart';
import '../domain/models.dart';
import '../l10n/l10n.dart';
import 'care_request_page.dart';
import 'common.dart';
import 'feedback_page.dart';
import 'photo_button.dart';

Future<void> showTreeSheet(BuildContext context, Tree tree) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.6,
    maxChildSize: 0.95,
    builder: (_, controller) => ScaffoldMessenger(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _TreeDetailsView(tree: tree, controller: controller),
      ),
    ),
  ),
);

class _TreeDetailsView extends StatefulWidget {
  const _TreeDetailsView({required this.tree, required this.controller});
  final Tree tree;
  final ScrollController controller;
  @override
  State<_TreeDetailsView> createState() => _TreeDetailsViewState();
}

class _TreeDetailsViewState extends State<_TreeDetailsView> {
  final _comment = TextEditingController();
  Condition? _condition;
  TreeDetails? _details;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(fillForm: true);
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _load({bool fillForm = false}) async {
    try {
      final details = await AppScope.read(context).repository.loadDetails(widget.tree.id);
      if (!mounted) return;
      final mine = details.ratings.where((r) => r.isMine).firstOrNull;
      setState(() {
        _details = details;
        _error = null;
        if (fillForm && mine != null) {
          _condition = mine.condition;
          _comment.text = mine.comment;
        }
      });
    } on AppException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _rate() async {
    if (_condition == null) throw const AppException('Wähle einen Zustand aus.');
    final state = AppScope.read(context);
    await state.repository.rateTree(widget.tree.id, _condition!, _comment.text);
    await Future.wait([_load(), state.loadTrees()]);
    if (mounted) showMessage(context, context.tr('Bewertung gespeichert'));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final text = Theme.of(context).textTheme;
    // Nach einer Bewertung liegt der Baum mit neuem Mittelwert im Zustand.
    final tree =
        state.trees.where((t) => t.id == widget.tree.id).firstOrNull ?? widget.tree;
    final details = _details;
    final rated = details?.ratings.any((r) => r.isMine) ?? false;
    return ListView(
      controller: widget.controller,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        Text(context.tr(tree.species), style: text.headlineSmall),
        Text(
          context.tr('Erfasst von {name} am {date}', {
            'name': context.tr(tree.createdBy),
            'date': context.date(tree.createdAt),
          }),
          style: text.bodyMedium,
        ),
        const SizedBox(height: 16),
        if (details != null) ...[
          if (details.photos.isEmpty)
            Card.outlined(
              margin: EdgeInsets.zero,
              child: SizedBox(
                height: 96,
                child: Center(child: Text(context.tr('Noch kein Foto von diesem Baum'))),
              ),
            )
          else
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: details.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _Photo(
                    details.photos[i],
                    label:
                        '${context.tr(tree.species)}, ${context.tr('Foto {n}', {'n': i + 1})}',
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: PhotoButton(
              onPhoto: (photo) async {
                await state.repository.addPhoto(tree.id, photo);
                await _load();
              },
            ),
          ),
        ],
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: ConditionDot(tree.condition, size: 24),
          title: Text(context.tr(tree.condition?.label ?? 'Ohne Bewertung')),
          subtitle: Text(
            context.tr('Mittel aus {count}', {
              'count': countLabel(
                tree.ratingCount,
                context.tr('Bewertung'),
                context.tr('Bewertungen'),
              ),
            }),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.straighten),
          title: Text(
            [
              context.tr('Krone ca. {n} m', {'n': tree.crownDiameterM}),
              if (tree.trunkGirthCm != null)
                context.tr('Stammumfang {n} cm', {'n': tree.trunkGirthCm!}),
            ].join(', '),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.place_outlined),
          title: Text(context.coordinates(tree.position)),
          subtitle: state.fix == null
              ? null
              : Text(
                  context.tr('{distance} entfernt', {
                    'distance': context.distance(
                      tree.position.distanceTo(state.fix!.position),
                    ),
                  }),
                ),
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          onPressed: () => openForm(context, CareRequestPage(tree: tree)),
          icon: const Icon(Icons.handyman_outlined),
          label: Text(context.tr('Baumpflege anfragen')),
        ),
        const Divider(height: 32),
        if (_error != null) ...[
          ErrorText(_error),
          TextButton(
            onPressed: () => _load(fillForm: true),
            child: Text(context.tr('Erneut laden')),
          ),
        ] else if (details == null)
          const Center(child: CircularProgressIndicator())
        else ...[
          Text(context.tr('Alle Bewertungen'), style: text.titleMedium),
          for (final r in details.ratings)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ConditionDot(r.condition, size: 24),
              title: Text(context.tr(r.condition.label)),
              subtitle: Text(
                [
                  if (r.comment.isNotEmpty) r.comment,
                  '${context.tr(r.author)}, ${context.date(r.date)}',
                ].join('\n'),
              ),
            ),
          const SizedBox(height: 16),
          Text(
            rated ? context.tr('Deine Bewertung ändern') : context.tr('Zustand bewerten'),
            style: text.titleMedium,
          ),
          const SizedBox(height: 8),
          ConditionPicker(
            value: _condition,
            onChanged: (v) => setState(() => _condition = v),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _comment,
            maxLength: 400,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: context.tr('Beobachtung (optional)'),
              hintText: context.tr('z. B. Pilzbefall am Stammfuß'),
            ),
          ),
          const SizedBox(height: 8),
          SubmitButton(label: context.tr('Bewertung speichern'), onSubmit: _rate),
        ],
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => openForm(context, FeedbackPage.bug(tree: tree)),
          icon: const Icon(Icons.flag_outlined),
          label: Text(context.tr('Fehler in diesem Eintrag melden')),
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo(this.photo, {required this.label});
  final TreePhoto photo;
  final String label;

  @override
  Widget build(BuildContext context) => photo.bytes != null
      ? Image.memory(photo.bytes!, height: 180, semanticLabel: label)
      : Image.network(
          photo.url!,
          height: 180,
          semanticLabel: label,
          errorBuilder: (_, _, _) => const SizedBox(
            width: 140,
            child: Center(child: Icon(Icons.broken_image_outlined)),
          ),
        );
}
