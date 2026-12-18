import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/theme.dart';
import 'package:animap_tracker/widgets.dart';

LatLng _latLng(Position p) => LatLng(p.lat, p.lon);

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  /// Remplace le téléchargement du fond de carte dans les tests.
  @visibleForTesting
  static TileProvider Function()? tileProvider;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _controller = MapController();
  final _resetTiles = StreamController<void>.broadcast();
  final _tileProvider = MapPage.tileProvider?.call() ?? NetworkTileProvider();

  int _hours = 1;
  Position? _tapped;
  bool _tileError = false;

  /// Ce que la caméra montre : elle se recadre seulement quand cela change,
  /// pas à chaque nouvelle position.
  Object? _framed;

  @override
  void dispose() {
    _controller.dispose();
    _resetTiles.close();
    super.dispose();
  }

  /// Positions des dernières heures choisies, comptées depuis la dernière reçue.
  List<Position> _track(List<Position> positions) {
    if (positions.isEmpty) return positions;
    final limit = positions.last.date.subtract(Duration(hours: _hours));
    return [
      for (final p in positions)
        if (!p.date.isBefore(limit)) p,
    ];
  }

  /// Cadre la caméra sur les points et les zones affichés.
  void _frame(List<LatLng> points, Iterable<Zone> zones) {
    if (points.isEmpty) return;
    const distance = Distance();
    _controller.fitCamera(
      CameraFit.coordinates(
        coordinates: [
          ...points,
          for (final zone in zones)
            for (final bearing in const [0, 90, 180, -90])
              distance.offset(LatLng(zone.lat, zone.lon), zone.radius, bearing),
        ],
        padding: const EdgeInsets.all(48),
        maxZoom: 17,
      ),
    );
  }

  /// Choisit le point du trajet le plus proche du doigt, à 30 pixels au plus.
  void _onTap(LatLng target, List<Position> track) {
    final camera = _controller.camera;
    final finger = camera.latLngToScreenOffset(target);
    Position? nearest;
    var best = 30.0;
    for (final p in track) {
      final d = (camera.latLngToScreenOffset(_latLng(p)) - finger).distance;
      if (d <= best) {
        best = d;
        nearest = p;
      }
    }
    setState(() => _tapped = nearest);
  }

  void _onTileError() {
    if (_tileError) return;
    // L'erreur peut arriver pendant la construction de la page
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _tileError = true);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _retryTiles() {
    setState(() => _tileError = false);
    _resetTiles.add(null);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final selected = state.selectedAnimal;
    final shown = selected == null ? state.animals : [selected];
    final track = selected == null
        ? const <Position>[]
        : _track(state.positionsOf(selected.id));
    final last = {
      for (final animal in shown)
        if (state.positionsOf(animal.id).isNotEmpty)
          animal: state.positionsOf(animal.id).last,
    };
    final zones = {for (final a in shown) a: ?state.zoneOf(a.id)};
    final points = [
      for (final p in track) _latLng(p),
      for (final p in last.values) _latLng(p),
    ];

    final framing = (selected?.id, _hours, points.isEmpty);
    if (framing != _framed) {
      _framed = framing;
      _tapped = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _frame(points, zones.values);
      });
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _animalChips(state, selected),
            if (selected != null) _periodButtons(),
            if (_tileError)
              _Message(context.tr('_mapError'), onRetry: _retryTiles),
            if (state.offline)
              _Message(context.tr('_positionsError'), onRetry: state.refresh),
            if (points.isEmpty) _Message(context.tr('_noPosition')),
            Expanded(
              child: Stack(
                children: [
                  _map(state, selected, track, last, zones),
                  if (points.isNotEmpty)
                    Positioned(
                      top: 12,
                      right: 12,
                      child: FloatingActionButton.small(
                        heroTag: 'recenter',
                        tooltip: context.tr('_recenter'),
                        onPressed: () => _frame(points, zones.values),
                        child: const Icon(Icons.center_focus_strong),
                      ),
                    ),
                  if (_tapped case final position?)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 28,
                      child: _PositionCard(
                        position,
                        onClose: () => setState(() => _tapped = null),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _animalChips(AppState state, Animal? selected) {
    Widget chip(String label, Animal? animal) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        label: Text(label),
        selected: selected?.id == animal?.id,
        onSelected: (_) => state.selectAnimal(animal?.id),
      ),
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          chip(context.tr('_all'), null),
          for (final a in state.animals)
            chip('${speciesEmoji(a.species)} ${a.name}', a),
        ],
      ),
    );
  }

  Widget _periodButtons() => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SegmentedButton<int>(
      showSelectedIcon: false,
      segments: [
        for (final hours in const [1, 6, 24])
          ButtonSegment(value: hours, label: Text('$hours h')),
      ],
      selected: {_hours},
      onSelectionChanged: (value) => setState(() => _hours = value.first),
    ),
  );

  Widget _map(
    AppState state,
    Animal? selected,
    List<Position> track,
    Map<Animal, Position> last,
    Map<Animal, Zone> zones,
  ) {
    return FlutterMap(
      mapController: _controller,
      options: MapOptions(
        initialCenter: const LatLng(46.5, 2.5), // France entière
        initialZoom: 5,
        maxZoom: 19,
        interactionOptions: const InteractionOptions(
          flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
        ),
        onTap: (_, target) => _onTap(target, track),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'animap_tracker', // exigé par OpenStreetMap
          tileProvider: _tileProvider,
          reset: _resetTiles.stream,
          evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
          errorTileCallback: (_, _, _) => _onTileError(),
        ),
        CircleLayer(
          circles: [
            for (final MapEntry(key: animal, value: zone) in zones.entries)
              CircleMarker(
                point: LatLng(zone.lat, zone.lon),
                radius: zone.radius,
                useRadiusInMeter: true,
                color: animalColor(animal.id).withValues(alpha: 0.12),
                borderColor: animalColor(animal.id),
                borderStrokeWidth: 2,
              ),
          ],
        ),
        if (selected != null && track.length > 1)
          PolylineLayer(
            polylines: [
              Polyline(
                points: [for (final p in track) _latLng(p)],
                color: animalColor(selected.id),
                strokeWidth: 3,
              ),
            ],
          ),
        if (selected != null)
          CircleLayer(
            circles: [
              for (final p in track)
                CircleMarker(
                  point: _latLng(p),
                  radius: identical(p, _tapped) ? 8 : 4,
                  color: Colors.white,
                  borderColor: animalColor(selected.id),
                  borderStrokeWidth: 2,
                ),
            ],
          ),
        MarkerLayer(
          markers: [
            for (final MapEntry(key: animal, value: position) in last.entries)
              Marker(
                point: _latLng(position),
                width: 44,
                height: 44,
                child: GestureDetector(
                  onTap: () => selected == null
                      ? state.selectAnimal(animal.id)
                      : setState(() => _tapped = position),
                  child: _AnimalMarker(animal),
                ),
              ),
          ],
        ),
        const Align(
          alignment: Alignment.bottomRight,
          child: ColoredBox(
            color: Color(0xCCFFFFFF),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '© OpenStreetMap contributors',
                style: TextStyle(fontSize: 11, color: Colors.black87),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AnimalMarker extends StatelessWidget {
  const _AnimalMarker(this.animal);

  final Animal animal;

  @override
  Widget build(BuildContext context) => Semantics(
    label: animal.name,
    button: true,
    child: Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: animalColor(animal.id), width: 3),
      ),
      child: ExcludeSemantics(
        child: Text(
          speciesEmoji(animal.species),
          style: const TextStyle(fontSize: 20),
          textScaler: TextScaler.noScaling,
        ),
      ),
    ),
  );
}

/// Bandeau d'information au-dessus de la carte.
class _Message extends StatelessWidget {
  const _Message(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: Theme.of(context).colorScheme.secondaryContainer,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    child: Row(
      children: [
        Expanded(child: Text(text)),
        if (onRetry != null)
          TextButton(onPressed: onRetry, child: Text(context.tr('_retry'))),
      ],
    ),
  );
}

class _PositionCard extends StatelessWidget {
  const _PositionCard(this.position, {required this.onClose});

  final Position position;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => AppCard(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                formatDate(position.date),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '${position.lat.toStringAsFixed(5)}, '
                '${position.lon.toStringAsFixed(5)}',
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: context.tr('_close'),
          onPressed: onClose,
          icon: const Icon(Icons.close),
        ),
      ],
    ),
  );
}
