import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/format.dart';
import '../domain/models.dart';
import 'common.dart';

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
      appBar: AppBar(title: const Text('Bäume in der Nähe')),
      body: RefreshIndicator(
        onRefresh: state.loadTrees,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            if (state.treesError != null)
              ListTile(
                leading: const Icon(Icons.cloud_off),
                title: Text(state.treesError!),
                trailing: TextButton(
                  onPressed: state.loadTrees,
                  child: const Text('Erneut laden'),
                ),
              )
            else if (trees.isEmpty && !state.loadingTrees)
              const ListTile(
                leading: Icon(Icons.park_outlined),
                title: Text('Hier ist noch kein Baum erfasst'),
                subtitle: Text('Verschiebe die Karte oder erfasse den ersten Baum.'),
              ),
            for (final tree in trees)
              ListTile(
                leading: ConditionDot(tree.condition, size: 28),
                title: Text(tree.species),
                subtitle: Text(
                  '${tree.condition?.label ?? 'Ohne Bewertung'} · '
                  '${countLabel(tree.ratingCount, 'Bewertung', 'Bewertungen')}',
                ),
                trailing: Text(formatDistance(tree.position.distanceTo(reference))),
                onTap: () => onOpen(tree),
              ),
            if (trees.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Zeigt den Kartenausschnitt, sortiert nach Entfernung '
                  '${state.fix == null ? 'zur Kartenmitte' : 'zu deinem Standort'}.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
