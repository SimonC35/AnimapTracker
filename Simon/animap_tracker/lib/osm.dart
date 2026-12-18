import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// Remplace le téléchargement du fond de carte dans les tests.
@visibleForTesting
TileProvider Function()? testTileProvider;

/// À créer une fois par carte, pas à chaque affichage.
TileProvider osmTileProvider() =>
    testTileProvider?.call() ?? NetworkTileProvider();

TileLayer osmTiles(
  TileProvider provider, {
  Stream<void>? reset,
  VoidCallback? onError,
}) => TileLayer(
  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
  userAgentPackageName: 'animap_tracker', // exigé par OpenStreetMap
  tileProvider: provider,
  reset: reset,
  evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
  errorTileCallback: (_, _, _) => onError?.call(),
);

/// Sans rotation, pour garder le nord en haut.
const mapInteraction = InteractionOptions(
  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
);

/// Mention obligatoire.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) => const Align(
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
  );
}
