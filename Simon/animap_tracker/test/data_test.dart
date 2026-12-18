import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/config.dart';
import 'package:animap_tracker/demo_data.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/repository.dart';

void main() {
  final start = DateTime.utc(2026, 6, 1, 12);
  late DateTime now;

  DemoRepository demo() => DemoRepository(random: Random(1), now: () => now);

  Future<AppState> openDemo() async {
    final state = AppState(demo());
    addTearDown(state.dispose);
    await state.login('simon@test.fr', 'secret');
    await pumpEventQueue();
    return state;
  }

  setUp(() {
    now = start;
    SharedPreferences.setMockInitialValues({});
  });

  test('distance entre deux points', () {
    // Un degré de latitude vaut environ 111,2 km
    expect(distanceMeters(48, -3, 49, -3), closeTo(111195, 10));
    expect(distanceMeters(48, -3, 48, -3), 0);
  });

  test("l'historique couvre 24 h, dans l'ordre", () {
    final track = newDemoPositions(Species.dog, [], start, Random(1));
    expect(track, hasLength(288));
    expect(track.last.date, start);
    for (var i = 1; i < track.length; i++) {
      expect(track[i].date.difference(track[i - 1].date), trackInterval);
    }
  });

  test('le chien sort de sa zone et y revient, pas les autres', () {
    for (var seed = 0; seed < 30; seed++) {
      for (final animal in demoAnimals) {
        final zone = demoZones[animal.id]!;
        final inside = newDemoPositions(
          animal.species, [], start, Random(seed),
        ).map(zone.contains).toList();
        if (animal.species == Species.dog) {
          final firstExit = inside.indexOf(false);
          expect(firstExit, isNonNegative, reason: 'graine $seed');
          expect(inside.skip(firstExit), contains(true));
        } else {
          expect(inside, everyElement(isTrue), reason: '${animal.name} $seed');
        }
      }
    }
  });

  test('animaux, positions et compte survivent à un redémarrage', () async {
    final first = await openDemo();
    final saved = first.positionsOf(1);
    first.logout();

    now = start.add(const Duration(hours: 1));
    final second = await openDemo();
    expect(second.animals.map((a) => a.name), ['Rex', 'Mina', 'Flocon']);
    expect(second.account!.email, 'simon@test.fr');
    expect(second.zoneOf(1)!.radius, 200);

    // L'ancien trajet est conservé, et l'heure d'absence est comblée
    final track = second.positionsOf(1);
    final kept = track.where((p) => !p.date.isAfter(start)).toList();
    expect(kept.last.lat, saved.last.lat);
    expect(track.last.date, now);
    expect(track.length - kept.length, 12);
  });

  test('en direct, une position de plus et rien au-delà de 24 h', () async {
    final state = await openDemo();
    for (var i = 0; i < 40; i++) {
      now = now.add(const Duration(seconds: 10));
      await state.refresh();
    }
    final track = state.positionsOf(2);
    expect(track.last.date, now);
    expect(track.length, greaterThan(300));
    expect(now.difference(track.first.date), lessThanOrEqualTo(const Duration(hours: 24)));
  });

  test('le mot de passe n\'est jamais enregistré', () async {
    await openDemo();
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect(prefs.getString(key), isNot(contains('secret')));
    }
  });

  test('une sauvegarde illisible redonne les valeurs de départ', () async {
    SharedPreferences.setMockInitialValues({
      'demo_animals': 'abîmé',
      'demo_zones': '[1]',
      'demo_positions': '{"1": [{}]}',
    });
    final data = await demo().load();
    expect(data.animals, hasLength(3));
    expect(data.zones, hasLength(3));
    expect(data.positions[1], hasLength(288));
  });

  test('les alertes gardent toutes leurs informations', () {
    final alert = Alert(
      id: 4,
      animalId: 1,
      type: AlertType.exit,
      position: Position(date: start, lat: 48.7, lon: -3.4),
      read: true,
    );
    final copy = Alert.fromJson(jsonDecode(jsonEncode(alert)));
    expect(copy.toJson().toString(), alert.toJson().toString());
  });

  test('serveur : seules les nouvelles positions sont ajoutées', () async {
    apiUrl = 'http://serveur.test:8000';
    addTearDown(() => apiUrl = '');
    Map<String, dynamic> point(int minute) => {
      'date': start.add(Duration(minutes: minute)).toIso8601String(),
      'location': {'type': 'Point', 'coordinates': [-3.4, 48.7]},
    };
    var status = 200;
    final client = MockClient((request) async {
      expect(request.url.path, '/api/gps-data/last/288/');
      return http.Response(jsonEncode([point(10), point(5), point(0)]), status);
    });
    await http.runWithClient(() async {
      final repository = ApiRepository();
      final animal = repository.defaultAnimals.first;
      final known = [Position.fromApi(point(0))];
      final added = await repository.newPositions(animal, known);
      expect(added.map((p) => p.date.minute), [5, 10]);
      expect(added.first.lat, 48.7);

      status = 500;
      expect(
        repository.newPositions(animal, known),
        throwsA(isA<DataException>()),
      );
      await pumpEventQueue();
    }, () => client);
  });
}
