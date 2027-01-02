import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/repository.dart';
import '../domain/models.dart';
import '../l10n/l10n.dart';
import 'botanical.dart';
import 'care_request_page.dart';
import 'common.dart';
import 'feedback_page.dart';
import 'photo_button.dart';
import 'tree_portrait.dart';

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
        _Header(tree),
        const SizedBox(height: 16),
        Wrap(
          spacing: 24,
          runSpacing: 12,
          children: [
            _Fact(
              context.tr('Krone'),
              context.tr('ca. {n} m', {'n': tree.crownDiameterM}),
            ),
            if (tree.trunkGirthCm != null)
              _Fact(context.tr('Stammumfang'), '${tree.trunkGirthCm} cm'),
            if (state.fix != null)
              _Fact(
                context.tr('Entfernung'),
                context.distance(tree.position.distanceTo(state.fix!.position)),
              ),
            _Fact(context.tr('Standort'), context.coordinates(tree.position)),
          ],
        ),
        if (details != null) ...[
          const SizedBox(height: 20),
          if (details.photos.isNotEmpty) ...[
            SizedBox(
              height: 180,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: details.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: _Photo(
                    details.photos[i],
                    label:
                        '${context.tr(tree.species)}, ${context.tr('Foto {n}', {'n': i + 1})}',
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          PhotoButton(
            onPhoto: (photo) async {
              await state.repository.addPhoto(tree.id, photo);
              await _load();
            },
          ),
        ],
        const SizedBox(height: 8),
        OutlinedButton.icon(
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
              leading: CrownMark(r.condition, size: 32),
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
            species: tree.species,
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
        const SizedBox(height: 16),
        Text(
          context.tr('Erfasst von {name} am {date}', {
            'name': context.tr(tree.createdBy),
            'date': context.date(tree.createdAt),
          }),
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
        TextButton.icon(
          onPressed: () => openForm(context, FeedbackPage.bug(tree: tree)),
          icon: const Icon(Icons.flag_outlined),
          label: Text(context.tr('Fehler in diesem Eintrag melden')),
        ),
      ],
    );
  }
}

/// Name und Zustand neben dem Baum, wie er in den Daten steht.
class _Header extends StatelessWidget {
  const _Header(this.tree);
  final Tree tree;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final name = context.tr(tree.species);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 44,
            child: Botanical.bushes(),
          ),
          Positioned(
            right: 8,
            top: 12,
            bottom: 0,
            width: 156,
            child: TreePortrait.of(tree),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 212),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 168, 48),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: scheme.onSecondaryContainer),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        name.replaceFirst(' ', '\n'),
                        semanticsLabel: name,
                        style: text.displaySmall,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      context.tr(tree.condition?.label ?? 'Ohne Bewertung'),
                      style: text.titleMedium,
                    ),
                    if (tree.ratingCount > 0)
                      Text(
                        context.tr('Mittel aus {count}', {
                          'count': countLabel(
                            tree.ratingCount,
                            context.tr('Bewertung'),
                            context.tr('Bewertungen'),
                          ),
                        }),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: text.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(value, style: text.titleSmall),
        ],
      ),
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
