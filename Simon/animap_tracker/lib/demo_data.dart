import 'dart:math';

/// Positions simulées d'un animal autour de Lannion, au même format que
/// l'API (/api/gps-data/last/n/) : la plus récente en premier, avec un point
/// toutes les 5 minutes comme le vrai collier. Par défaut, 24 heures.
List<Map<String, dynamic>> demoPoints({int count = 288, DateTime? now}) {
  const centerLat = 48.7450;
  const centerLon = -3.4200;
  const metersPerDegree = 111320.0;
  final metersPerDegreeLon = metersPerDegree * cos(centerLat * pi / 180);

  final random = Random(1); // graine fixe : toujours le même trajet
  final last = (now ?? DateTime.now()).toUtc();
  final points = <Map<String, dynamic>>[];
  var x = 0.0, y = 0.0; // mètres depuis le centre
  var heading = 0.0;

  for (var i = 0; i < count; i++) {
    points.add({
      'id_data': i + 1,
      'date': last
          .subtract(Duration(minutes: 5 * (count - 1 - i)))
          .toIso8601String(),
      'location': {
        'type': 'Point',
        'coordinates': [
          centerLon + x / metersPerDegreeLon,
          centerLat + y / metersPerDegree,
        ],
      },
      'hdop': null,
      'speed': null,
      'course': null,
      'sats': null,
      'id_objet': 1,
    });

    // L'animal broute ou avance, et revient vers le centre s'il s'éloigne.
    heading = sqrt(x * x + y * y) > 300
        ? atan2(-y, -x) + (random.nextDouble() - 0.5)
        : heading + (random.nextDouble() - 0.5) * 2;
    final step = random.nextDouble() < 0.4
        ? random.nextDouble() * 5
        : 15 + random.nextDouble() * 45;
    x += cos(heading) * step;
    y += sin(heading) * step;
  }
  return points.reversed.toList();
}
