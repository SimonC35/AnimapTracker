import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';

/// Fond de carte sans Internet : une image transparente, ou une erreur.
class FakeTiles extends TileProvider {
  static bool broken = false;

  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(
        broken
            ? utf8.encode('pas une image')
            : base64Decode(
                'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
                'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
              ),
      );
}
