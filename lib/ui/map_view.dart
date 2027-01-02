import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../config.dart';
import '../data/repository.dart';
import '../domain/models.dart';
import '../l10n/l10n.dart';
import 'common.dart';
import 'theme.dart';

LatLng _latLng(GeoPoint p) => LatLng(p.lat, p.lon);

class MapView extends StatefulWidget {
  const MapView({super.key, required this.onOpen});
  final ValueChanged<Tree> onOpen;
  @override
  State<MapView> createState() => MapViewState();
}

class MapViewState extends State<MapView> {
  final _controller = MapController();
  Timer? _debounce;
  bool _locating = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void moveTo(GeoPoint point) =>
      _controller.move(_latLng(point), math.max(_controller.camera.zoom, 18));

  void _loadVisible([Duration delay = const Duration(milliseconds: 400)]) {
    _debounce?.cancel();
    _debounce = Timer(delay, () {
      if (!mounted) return;
      final camera = _controller.camera;
      final center = GeoPoint(camera.center.latitude, camera.center.longitude);
      final corner = camera.visibleBounds.northEast;
      AppScope.read(context).loadTrees(
        around: center,
        radius: center.distanceTo(GeoPoint(corner.latitude, corner.longitude)),
      );
    });
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final fix = await AppScope.read(context).locate();
      if (mounted) moveTo(fix.position);
    } on AppException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  void _zoom(double delta) =>
      _controller.move(_controller.camera.center, _controller.camera.zoom + delta);

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final fix = state.fix;
    return Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: _latLng(state.center),
            initialZoom: 17,
            minZoom: 5,
            maxZoom: 20,
            backgroundColor: scheme.surfaceContainerHighest,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
            onMapReady: () => _loadVisible(Duration.zero),
            onPositionChanged: (_, _) => _loadVisible(),
          ),
          children: [
            TileLayer(
              urlTemplate: Config.tileUrl,
              userAgentPackageName: 'de.kronendach.app',
              maxNativeZoom: 18,
            ),
            if (fix != null)
              CircleLayer(
                circles: [
                  CircleMarker(
                    point: _latLng(fix.position),
                    radius: fix.accuracyM,
                    useRadiusInMeter: true,
                    color: scheme.primary.withValues(alpha: 0.12),
                    borderColor: scheme.primary.withValues(alpha: 0.4),
                    borderStrokeWidth: 1,
                  ),
                  CircleMarker(
                    point: _latLng(fix.position),
                    radius: 7,
                    color: scheme.primary,
                    borderColor: Colors.white,
                    borderStrokeWidth: 2,
                  ),
                ],
              ),
            _CrownLayer(trees: state.trees, onOpen: widget.onOpen),
            const Align(alignment: Alignment.bottomLeft, child: _MapCaption()),
          ],
        ),
        if (state.loadingTrees)
          const Align(alignment: Alignment.topCenter, child: LinearProgressIndicator()),
        Positioned(
          left: 12,
          top: 12,
          right: 76,
          child: Align(
            alignment: Alignment.topLeft,
            child: state.treesError == null ? const _Legend() : _ErrorCard(state),
          ),
        ),
        Positioned(
          right: 12,
          top: 12,
          child: Column(
            spacing: 8,
            children: [
              IconButton.filledTonal(
                tooltip: context.tr('Mein Standort'),
                onPressed: _locating ? null : _locate,
                icon: _locating
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              ),
              IconButton.filledTonal(
                tooltip: context.tr('Hineinzoomen'),
                onPressed: () => _zoom(1),
                icon: const Icon(Icons.add),
              ),
              IconButton.filledTonal(
                tooltip: context.tr('Herauszoomen'),
                onPressed: () => _zoom(-1),
                icon: const Icon(Icons.remove),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Bäume als Kreise in echter Kronengröße, farbig nach Zustand.
class _CrownLayer extends StatelessWidget {
  const _CrownLayer({required this.trees, required this.onOpen});
  final List<Tree> trees;
  final ValueChanged<Tree> onOpen;

  static const _minSize = 16.0;
  static const _tapSize = 40.0;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final metersPerPixel =
        156543.03392 *
        math.cos(camera.center.latitude * math.pi / 180) /
        math.pow(2, camera.zoom);
    return MarkerLayer(
      markers: [
        // Große Kronen zuerst, damit kleine darüber antippbar bleiben.
        for (final tree in [
          ...trees,
        ]..sort((a, b) => b.crownDiameterM.compareTo(a.crownDiameterM)))
          _marker(
            context,
            tree,
            math.max(_minSize, tree.crownDiameterM / metersPerPixel),
          ),
      ],
    );
  }

  Marker _marker(BuildContext context, Tree tree, double size) {
    final tap = math.max(size, _tapSize);
    return Marker(
      point: _latLng(tree.position),
      width: tap,
      height: tap,
      child: Semantics(
        button: true,
        label:
            '${context.tr(tree.species)}, ${context.tr(tree.condition?.label ?? 'ohne Bewertung')}',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onOpen(tree),
          child: Center(
            child: SizedBox.square(
              dimension: size,
              child: _CrownCircle(color: conditionColor(context, tree.condition)),
            ),
          ),
        ),
      ),
    );
  }
}

/// Quellenvermerk mit den Links, die basemap.de verlangt.
class _MapCaption extends StatelessWidget {
  const _MapCaption();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.8),
    child: Wrap(
      children: [
        _link(context, '© GeoBasis-DE / BKG (2026)', 'https://www.bkg.bund.de'),
        _link(context, 'CC BY 4.0', 'https://creativecommons.org/licenses/by/4.0/'),
      ],
    ),
  );

  Widget _link(BuildContext context, String label, String url) => InkWell(
    onTap: () => launchUrl(Uri.parse(url)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Text(label, style: Theme.of(context).textTheme.labelSmall),
    ),
  );
}

class _Legend extends StatefulWidget {
  const _Legend();
  @override
  State<_Legend> createState() => _LegendState();
}

class _LegendState extends State<_Legend> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => setState(() => _open = !_open),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.tr('Zustand'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                Icon(_open ? Icons.expand_less : Icons.expand_more, size: 20),
              ],
            ),
            if (_open)
              for (final c in Condition.values)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [ConditionDot(c), Text(context.tr(c.label))],
                ),
          ],
        ),
      ),
    ),
  );
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard(this.state);
  final AppState state;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    color: Theme.of(context).colorScheme.errorContainer,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(context.tr(state.treesError!)),
          TextButton(onPressed: state.loadTrees, child: Text(context.tr('Erneut laden'))),
        ],
      ),
    ),
  );
}

/// Halbtransparente Krone mit Stamm in der Mitte.
class _CrownCircle extends StatelessWidget {
  const _CrownCircle({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: color.withValues(alpha: 0.7),
      border: Border.all(color: color, width: 2),
    ),
    child: Center(
      child: Container(
        width: 5,
        height: 5,
        decoration: const BoxDecoration(shape: BoxShape.circle, color: Palette.slateDeep),
      ),
    ),
  );
}
