import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/theme.dart';
import 'package:animap_tracker/widgets.dart';

/// Réglage de la zone d'un animal : le centre sur la carte, le rayon au curseur.
class ZonePage extends StatefulWidget {
  const ZonePage(this.animal, {super.key});

  final Animal animal;

  static Future<void> open(BuildContext context, Animal animal) =>
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => ZonePage(animal)),
      );

  @override
  State<ZonePage> createState() => _ZonePageState();
}

class _ZonePageState extends State<ZonePage> {
  static const _min = 20.0;
  static const _max = 1000.0;

  final _tileProvider = osmTileProvider();
  LatLng? _center;
  double _radius = 100;

  @override
  void initState() {
    super.initState();
    final state = context.read<AppState>();
    final zone = state.zoneOf(widget.animal.id);
    final last = state.positionsOf(widget.animal.id).lastOrNull;
    if (zone != null) {
      _center = LatLng(zone.lat, zone.lon);
      _radius = zone.radius.clamp(_min, _max);
    } else if (last != null) {
      _center = LatLng(last.lat, last.lon);
    }
  }

  Future<void> _save(LatLng center) async {
    final state = context.read<AppState>();
    Navigator.pop(context);
    await state.setZone(
      widget.animal.id,
      Zone(lat: center.latitude, lon: center.longitude, radius: _radius),
    );
  }

  Future<void> _delete() async {
    final state = context.read<AppState>();
    Navigator.pop(context);
    await state.removeZone(widget.animal.id);
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final animal = widget.animal;
    final center = _center;
    final last = state.positionsOf(animal.id).lastOrNull;
    final color = animalColor(animal.id);

    return Scaffold(
      appBar: AppBar(
        title: Text('${context.tr('_zone')} : ${animal.name}'),
        actions: [
          if (state.zoneOf(animal.id) != null)
            IconButton(
              tooltip: context.tr('_delete'),
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(context.tr('_zoneHelp')),
          ),
          Expanded(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center ?? const LatLng(46.5, 2.5),
                initialZoom: center == null ? 5 : (_radius > 300 ? 14 : 16),
                maxZoom: 19,
                interactionOptions: mapInteraction,
                onTap: (_, point) => setState(() => _center = point),
              ),
              children: [
                osmTiles(_tileProvider),
                if (center != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: center,
                        radius: _radius,
                        useRadiusInMeter: true,
                        color: color.withValues(alpha: 0.15),
                        borderColor: color,
                        borderStrokeWidth: 2,
                      ),
                      CircleMarker(point: center, radius: 5, color: color),
                    ],
                  ),
                if (last != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(last.lat, last.lon),
                        width: 44,
                        height: 44,
                        // Laisse passer l'appui pour placer le centre dessous
                        child: IgnorePointer(child: AnimalMarker(animal)),
                      ),
                    ],
                  ),
                const OsmAttribution(),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  Text('${context.tr('_radius')} : ${_radius.round()} m'),
                  Slider(
                    min: _min,
                    max: _max,
                    divisions: 98, // de 10 m en 10 m
                    value: _radius,
                    label: '${_radius.round()} m',
                    onChanged: (value) => setState(() => _radius = value),
                  ),
                  FilledButton(
                    onPressed: center == null ? null : () => _save(center),
                    child: Text(context.tr('_save')),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
