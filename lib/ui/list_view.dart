import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../l10n/l10n.dart';
import 'botanical.dart';
import 'tree_portrait.dart';

class TreeListView extends StatelessWidget {
  const TreeListView({super.key, required this.onOpen});
  final ValueChanged<Tree> onOpen;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reference = state.reference;
    final trees = [...state.trees]
      ..sort(
        (a, b) =>
            a.position.distanceTo(reference).compareTo(b.position.distanceTo(reference)),
      );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Bäume in der Nähe'))),
      body: RefreshIndicator(
        onRefresh: state.loadTrees,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            if (state.treesError != null)
              ListTile(
                leading: const Icon(Icons.cloud_off),
                title: Text(context.tr(state.treesError!)),
                trailing: TextButton(
                  onPressed: state.loadTrees,
                  child: Text(context.tr('Erneut laden')),
                ),
              )
            else if (trees.isEmpty && !state.loadingTrees)
              Padding(
                padding: EdgeInsets.all(16),
                child: Card(
                  margin: EdgeInsets.zero,
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      SizedBox(height: 148, child: Botanical.banner()),
                      ListTile(
                        title: Text(context.tr('Hier ist noch kein Baum erfasst')),
                        subtitle: Text(
                          context.tr(
                            'Verschiebe die Karte oder erfasse den ersten Baum.',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            for (final tree in trees)
              ListTile(
                leading: TreeTile(child: TreePortrait.of(tree)),
                minVerticalPadding: 6,
                titleTextStyle: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
                title: Text(context.tr(tree.species)),
                subtitle: Text(
                  '${context.tr(tree.condition?.label ?? 'Ohne Bewertung')}, '
                  '${countLabel(tree.ratingCount, context.tr('Bewertung'), context.tr('Bewertungen'))}',
                ),
                trailing: Text(context.distance(tree.position.distanceTo(reference))),
                onTap: () => onOpen(tree),
              ),
            if (trees.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  state.fix == null
                      ? context.tr(
                          'Zeigt den Kartenausschnitt, sortiert nach Entfernung zur Kartenmitte.',
                        )
                      : context.tr(
                          'Zeigt den Kartenausschnitt, sortiert nach Entfernung zu deinem Standort.',
                        ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
