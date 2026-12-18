import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/alert_page.dart';
import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/config.dart';
// Main Class => NavigationProvider
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/theme.dart';
import 'package:animap_tracker/widgets.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final state = context.watch<AppState>();
    final navigation = context.read<NavigationProvider>();
    final alerts = state.alerts.reversed.take(3).toList();
    final unread = state.unreadAlerts;

    return Scaffold(
      body: Column(
        children: [
          TopBanner(
            height: height / 2 * 0.35,
            startColor: AppColors.green,
            endColor: AppColors.greenLight,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (demoMode) const _DemoLabel(),
                _Section(context.tr('_map'), onSeeAll: () {
                  state.selectAnimal(null);
                  navigation.changeTab(2);
                }),
                _MiniMap(
                  onTap: () {
                    state.selectAnimal(null);
                    navigation.changeTab(2);
                  },
                ),
                _Section(
                  context.tr('_myAnimals'),
                  onSeeAll: () => navigation.changeTab(1),
                ),
                AppCard(
                  onTap: () => navigation.changeTab(1),
                  child: state.animals.isEmpty
                      ? Text(context.tr('_noAnimal'))
                      : Column(
                          children: [
                            for (final a in state.animals) _AnimalRow(a),
                          ],
                        ),
                ),
                _Section(
                  unread == 0
                      ? context.tr('_lastAlerts')
                      : '${context.tr('_lastAlerts')} ($unread)',
                  onSeeAll: () => navigation.changeTab(3),
                ),
                if (alerts.isEmpty)
                  AppCard(
                    onTap: () => navigation.changeTab(3),
                    child: Text(context.tr('_noAlert')),
                  ),
                for (final alert in alerts)
                  AlertTile(alert, key: ValueKey(alert.id)),
                if (state.animals.isNotEmpty) ...[
                  SectionTitle(context.tr('_today')),
                  const _Stats(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DemoLabel extends StatelessWidget {
  const _DemoLabel();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Icon(Icons.science_outlined, size: 16, color: Colors.grey.shade700),
      const SizedBox(width: 6),
      Flexible(
        child: Text(
          context.tr('_demo'),
          style: TextStyle(color: Colors.grey.shade700),
        ),
      ),
    ],
  );
}

class _Section extends StatelessWidget {
  const _Section(this.title, {required this.onSeeAll});

  final String title;
  final VoidCallback onSeeAll;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(flex: 3, child: SectionTitle(title)),
      Flexible(
        flex: 2,
        child: TextButton(
          onPressed: onSeeAll,
          child: Text(context.tr('_seeAll')),
        ),
      ),
    ],
  );
}

class _AnimalRow extends StatelessWidget {
  const _AnimalRow(this.animal);

  final Animal animal;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text('${speciesEmoji(animal.species)} ${animal.name}')),
        Expanded(child: ZoneStatus(animal.id)),
      ],
    ),
  );
}

/// Dernière position de tous les animaux. La carte les garde tous visibles.
class _MiniMap extends StatefulWidget {
  const _MiniMap({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_MiniMap> createState() => _MiniMapState();
}

class _MiniMapState extends State<_MiniMap> {
  final _controller = MapController();
  final _tileProvider = osmTileProvider();
  String? _framed;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final last = {
      for (final a in state.animals)
        a: ?state.positionsOf(a.id).lastOrNull,
    };
    final points = [for (final p in last.values) LatLng(p.lat, p.lon)];

    if (points.isEmpty) {
      _framed = null;
      return AppCard(
        onTap: widget.onTap,
        child: Text(context.tr('_noPosition')),
      );
    }

    final framing = points.join();
    if (framing != _framed) {
      _framed = framing;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _controller.fitCamera(
          CameraFit.coordinates(
            coordinates: points,
            padding: const EdgeInsets.all(36),
            maxZoom: 16,
          ),
        );
      });
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        height: 200,
        child: Stack(
          children: [
            IgnorePointer(
              child: FlutterMap(
                mapController: _controller,
                options: MapOptions(
                  initialCenter: points.first,
                  initialZoom: 15,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  osmTiles(_tileProvider),
                  MarkerLayer(
                    markers: [
                      for (final MapEntry(key: animal, value: p)
                          in last.entries)
                        Marker(
                          point: LatLng(p.lat, p.lon),
                          width: 40,
                          height: 40,
                          child: AnimalMarker(animal),
                        ),
                    ],
                  ),
                  const OsmAttribution(),
                ],
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: Semantics(
                  button: true,
                  label: context.tr('_map'),
                  child: InkWell(onTap: widget.onTap),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Distance et temps hors zone de chaque animal depuis minuit.
class _Stats extends StatelessWidget {
  const _Stats();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final now = DateTime.now();
    final midnight = DateTime(now.year, now.month, now.day);

    Widget row(String name, String distance, String outside, TextStyle? style) =>
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(flex: 4, child: Text(name, style: style)),
              Expanded(flex: 3, child: Text(distance, style: style)),
              Expanded(flex: 3, child: Text(outside, style: style)),
            ],
          ),
        );

    return AppCard(
      child: Column(
        children: [
          row(
            '',
            context.tr('_distance'),
            context.tr('_outsideTime'),
            const TextStyle(fontWeight: FontWeight.bold),
          ),
          for (final a in state.animals)
            () {
              final stats = trackStats(
                state.positionsOf(a.id),
                state.zoneOf(a.id),
                midnight,
              );
              final outside = stats.outside;
              return row(
                '${speciesEmoji(a.species)} ${a.name}',
                formatDistance(stats.distance, state.lang),
                outside == null
                    ? context.tr('_noZone')
                    : formatDuration(outside),
                null,
              );
            }(),
        ],
      ),
    );
  }
}

class TopBanner extends StatelessWidget {

  final double height;
  final Color startColor;
  final Color endColor;

  const TopBanner({super.key, 
    this.height = 100,
    this.startColor = Colors.blue,
    this.endColor = Colors.purple,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          height: height,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [startColor, endColor],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)), // Coins arrondis en bas
          ),
        ),
        Positioned(
          top: 40, 
          right: 40,
          child: IconButtonWidget(
            icon: Icons.person,
            onPressed: () {
              context.read<NavigationProvider>().changeTab(4);
            },
          ),
        ),
        Positioned(
          top: 35,
          left: 40,
          child: AssetImageWidget(imagePath: "assets/images/Map.png"),
        ),
      ],
    );
  }
}

class IconButtonWidget extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const IconButtonWidget({super.key, required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      color: const Color.fromARGB(255, 134, 212, 131),
      onPressed: onPressed,
      icon: Icon(icon, size: 45),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color.fromARGB(255, 50, 85, 64),
        padding: EdgeInsets.symmetric(horizontal: 15, vertical: 15),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

class AssetImageWidget extends StatelessWidget {
  final String imagePath;

  const AssetImageWidget({super.key, required this.imagePath});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Image.asset(
        imagePath,
        width: 60,
        height: 90,
        fit: BoxFit.cover,
      ),
    );
  }
}
