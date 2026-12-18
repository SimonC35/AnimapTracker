import 'dart:math';

enum Species { dog, cat, rabbit, other }

class Animal {
  const Animal({required this.id, required this.name, required this.species});

  final int id;
  final String name;
  final Species species;

  Animal.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      species = Species.values.byName(json['species'] as String);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'species': species.name,
  };
}

/// Une position GPS. Les dates sont toujours en UTC.
class Position {
  const Position({required this.date, required this.lat, required this.lon});

  final DateTime date;
  final double lat;
  final double lon;

  Position.fromJson(Map<String, dynamic> json)
    : date = DateTime.parse(json['date'] as String).toUtc(),
      lat = (json['lat'] as num).toDouble(),
      lon = (json['lon'] as num).toDouble();

  Map<String, dynamic> toJson() => {
    'date': date.toIso8601String(),
    'lat': lat,
    'lon': lon,
  };

  /// Format du serveur (GeoJSON : longitude en premier).
  factory Position.fromApi(Map<String, dynamic> json) {
    final coordinates = json['location']['coordinates'] as List;
    return Position(
      date: DateTime.parse(json['date'] as String).toUtc(),
      lat: (coordinates[1] as num).toDouble(),
      lon: (coordinates[0] as num).toDouble(),
    );
  }
}

/// Zone autorisée d'un animal : un centre et un rayon en mètres.
class Zone {
  const Zone({required this.lat, required this.lon, required this.radius});

  final double lat;
  final double lon;
  final double radius;

  Zone.fromJson(Map<String, dynamic> json)
    : lat = (json['lat'] as num).toDouble(),
      lon = (json['lon'] as num).toDouble(),
      radius = (json['radius'] as num).toDouble();

  Map<String, dynamic> toJson() => {'lat': lat, 'lon': lon, 'radius': radius};

  /// L'animal doit dépasser sa zone d'autant de mètres pour être déclaré
  /// sorti : l'imprécision du GPS ne déclenche pas d'alerte.
  static const exitMargin = 20.0;

  bool contains(Position position) =>
      distanceMeters(lat, lon, position.lat, position.lon) <= radius;

  /// Une fois sorti, l'animal doit vraiment rentrer dans le cercle.
  bool isOutside(Position position, {required bool wasOutside}) =>
      distanceMeters(lat, lon, position.lat, position.lon) >
      radius + (wasOutside ? 0 : exitMargin);
}

enum AlertType { exit, entry }

class Alert {
  const Alert({
    required this.id,
    required this.animalId,
    required this.type,
    required this.position,
    this.read = false,
  });

  final int id;
  final int animalId;
  final AlertType type;
  final Position position;
  final bool read;

  Alert asRead() => Alert(
    id: id,
    animalId: animalId,
    type: type,
    position: position,
    read: true,
  );

  Alert.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      animalId = json['animalId'] as int,
      type = AlertType.values.byName(json['type'] as String),
      position = Position.fromJson(json['position'] as Map<String, dynamic>),
      read = json['read'] as bool;

  Map<String, dynamic> toJson() => {
    'id': id,
    'animalId': animalId,
    'type': type.name,
    'position': position.toJson(),
    'read': read,
  };
}

/// Le mot de passe n'est volontairement jamais conservé ici.
class Account {
  const Account({required this.name, required this.email});

  final String name;
  final String email;

  Account.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      email = json['email'] as String;

  Map<String, dynamic> toJson() => {'name': name, 'email': email};
}

/// Distance entre deux points, en mètres (formule de haversine).
double distanceMeters(double lat1, double lon1, double lat2, double lon2) {
  const earthRadius = 6371000.0;
  const rad = pi / 180;
  final a =
      pow(sin((lat2 - lat1) * rad / 2), 2) +
      cos(lat1 * rad) * cos(lat2 * rad) * pow(sin((lon2 - lon1) * rad / 2), 2);
  return 2 * earthRadius * asin(min(1, sqrt(a)));
}

/// Distance parcourue en mètres, et temps passé hors de la zone (null sans
/// zone), depuis [since].
({double distance, Duration? outside}) trackStats(
  List<Position> positions,
  Zone? zone,
  DateTime since,
) {
  var distance = 0.0;
  var outside = Duration.zero;
  var isOutside = false;
  Position? previous;
  for (final p in positions) {
    if (p.date.isBefore(since)) continue;
    if (previous != null) {
      distance += distanceMeters(previous.lat, previous.lon, p.lat, p.lon);
      if (isOutside) outside += p.date.difference(previous.date);
    }
    isOutside = zone?.isOutside(p, wasOutside: isOutside) ?? false;
    previous = p;
  }
  return (distance: distance, outside: zone == null ? null : outside);
}
