import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../domain/models.dart';
import '../l10n/l10n.dart';
import 'add_tree_page.dart';
import 'common.dart';
import 'list_view.dart';
import 'map_view.dart';
import 'profile_view.dart';
import 'tree_sheet.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _map = GlobalKey<MapViewState>();
  int _index = 0;

  static const _destinations = [
    (Icons.map_outlined, Icons.map, 'Karte'),
    (Icons.format_list_bulleted, Icons.format_list_bulleted, 'Liste'),
    (Icons.person_outline, Icons.person, 'Profil'),
  ];

  void _select(int index) {
    setState(() => _index = index);
    if (index == 2) AppScope.read(context).loadStats();
  }

  Future<void> _addTree() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute<AddTreeResult>(
        fullscreenDialog: true,
        builder: (_) => const AddTreePage(),
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _index = 0);
    _map.currentState?.moveTo(result.position);
    AppScope.read(context).loadTrees(around: result.position);
    showMessage(
      context,
      result.failedPhotos == 0
          ? context.tr('Baum gespeichert')
          : result.failedPhotos == 1
          ? context.tr(
              'Baum gespeichert, aber 1 Foto nicht hochgeladen. Ergänze es beim Baum.',
            )
          : context.tr(
              context.tr(
                'Baum gespeichert, aber {n} Fotos nicht hochgeladen. Ergänze sie beim Baum.',
              ),
              {'n': result.failedPhotos},
            ),
    );
  }

  void _openTree(Tree tree) => showTreeSheet(context, tree);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final body = IndexedStack(
      index: _index,
      children: [
        MapView(key: _map, onOpen: _openTree),
        TreeListView(onOpen: _openTree),
        const ProfileView(),
      ],
    );
    final fab = FloatingActionButton.extended(
      onPressed: _addTree,
      icon: const Icon(Icons.add),
      label: Text(context.tr('Baum erfassen')),
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: wide
            ? Row(
                children: [
                  NavigationRail(
                    selectedIndex: _index,
                    onDestinationSelected: _select,
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      for (final (icon, selected, label) in _destinations)
                        NavigationRailDestination(
                          icon: Icon(icon),
                          selectedIcon: Icon(selected),
                          label: Text(context.tr(label)),
                        ),
                    ],
                  ),
                  Expanded(child: body),
                ],
              )
            : body,
      ),
      floatingActionButton: _index == 2 ? null : fab,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: _select,
              destinations: [
                for (final (icon, selected, label) in _destinations)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: context.tr(label),
                  ),
              ],
            ),
    );
  }
}
