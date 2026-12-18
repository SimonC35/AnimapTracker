import 'dart:math';

import 'package:animap_tracker/models.dart';

const demoAnimals = [
  Animal(id: 1, name: 'Rex', species: Species.dog),
  Animal(id: 2, name: 'Mina', species: Species.cat),
  Animal(id: 3, name: 'Flocon', species: Species.rabbit),
];

/// Le chien se promène jusqu'à 300 m : il sort régulièrement de sa zone.
/// Le chat et le lapin restent dans la leur.
const demoZones = {
  1: Zone(lat: 48.7450, lon: -3.4200, radius: 200),
  2: Zone(lat: 48.7475, lon: -3.4160, radius: 150),
  3: Zone(lat: 48.7440, lon: -3.4235, radius: 50),
};

/// Intervalle entre deux points de l'historique, comme le vrai collier.
const trackInterval = Duration(minutes: 5);

/// Habitudes d'une espèce : son territoire et ses déplacements, en mètres.
typedef _Habits = ({
  double lat,
  double lon,
  double roam,
  double minStep,
  double maxStep,
});

_Habits _habits(Species species) => switch (species) {
  Species.dog => (lat: 48.7450, lon: -3.4200, roam: 300, minStep: 15, maxStep: 60),
  Species.rabbit => (lat: 48.7440, lon: -3.4235, roam: 25, minStep: 2, maxStep: 8),
  _ => (lat: 48.7475, lon: -3.4160, roam: 90, minStep: 5, maxStep: 30),
};

/// Position suivante de l'animal, dans la continuité de son trajet.
Position nextDemoPosition(
  Species species,
  List<Position> track,
  DateTime date,
  Random random,
) {
  final habits = _habits(species);
  if (track.isEmpty) {
    return Position(date: date, lat: habits.lat, lon: habits.lon);
  }

  const metersPerDegree = 111320.0;
  final metersPerDegreeLon = metersPerDegree * cos(habits.lat * pi / 180);
  double x(Position p) => (p.lon - habits.lon) * metersPerDegreeLon;
  double y(Position p) => (p.lat - habits.lat) * metersPerDegree;

  final last = track.last;
  final previous = track.length > 1 ? track[track.length - 2] : last;

  // L'animal se repose ou avance, et revient vers le centre s'il s'éloigne.
  final tooFar = sqrt(x(last) * x(last) + y(last) * y(last)) > habits.roam;
  final heading = tooFar
      ? atan2(-y(last), -x(last)) + (random.nextDouble() - 0.5)
      : atan2(y(last) - y(previous), x(last) - x(previous)) +
            (random.nextDouble() - 0.5) * 2;
  final step = random.nextDouble() < 0.4
      ? random.nextDouble() * habits.minStep
      : habits.minStep +
            random.nextDouble() * (habits.maxStep - habits.minStep);

  return Position(
    date: date,
    lat: last.lat + sin(heading) * step / metersPerDegree,
    lon: last.lon + cos(heading) * step / metersPerDegreeLon,
  );
}

/// Nouvelles positions depuis [track], de la plus ancienne à la plus récente :
/// - sans historique, les dernières 24 heures ;
/// - après une absence, un point toutes les 5 minutes pour combler le trou ;
/// - sinon une seule position, pour simuler le direct en accéléré.
List<Position> newDemoPositions(
  Species species,
  List<Position> track,
  DateTime now,
  Random random,
) {
  final dayAgo = now.subtract(const Duration(hours: 24));
  final result = <Position>[];
  final all = [...track];

  var date = track.isEmpty || track.last.date.isBefore(dayAgo)
      ? dayAgo
      : track.last.date;
  while (now.difference(date) >= trackInterval) {
    date = date.add(trackInterval);
    final position = nextDemoPosition(species, all, date, random);
    all.add(position);
    result.add(position);
  }
  if (result.isEmpty && now.isAfter(date)) {
    result.add(nextDemoPosition(species, all, now, random));
  }
  return result;
}
