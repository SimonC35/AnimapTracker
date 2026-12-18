import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/notifications.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';

import 'fake_tiles.dart';

/// Rex se trouve là où le test le décide ; les autres n'ont pas de position.
class ScriptedRepository extends DemoRepository {
  List<Position> next = [];

  @override
  Future<List<Position>> newPositions(Animal a, List<Position> known) async {
    if (a.id != 1) return [];
    final result = next;
    next = [];
    return result;
  }
}

class FakeNotifications implements Notifications {
  final shown = <String>[];
  bool asked = false;

  @override
  Future<void> init(void Function(int) onTap) async {}
  @override
  Future<void> askPermission() async => asked = true;
  @override
  Future<void> show({
    required int animalId,
    required int alertId,
    required String channel,
    required String title,
    required String body,
  }) async => shown.add(title);
}

void main() {
  late ScriptedRepository repository;
  late FakeNotifications notifications;
  late AppState state;
  var minute = 0;

  /// Position à [meters] au nord du centre de la zone de Rex (rayon 200 m).
  Position at(double meters) => Position(
    date: DateTime.utc(2026, 6, 1, 12).add(Duration(minutes: minute++)),
    lat: 48.7450 + meters / 111195,
    lon: -3.4200,
  );

  Future<void> move(List<double> meters) async {
    repository.next = [for (final m in meters) at(m)];
    await state.refresh();
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testTileProvider = FakeTiles.new;
    FakeTiles.broken = false;
    minute = 0;
    repository = ScriptedRepository();
    notifications = FakeNotifications();
    state = AppState(repository, notifications: notifications);
  });

  Future<void> start() async {
    repository.next = [at(0)];
    await state.login('simon@test.fr', 'secret');
    await pumpEventQueue();
  }

  List<AlertType> types() => [for (final a in state.alerts) a.type];

  group('règles', () {
    setUp(start);
    tearDown(() => state.dispose());

    test('une seule alerte par sortie, puis une au retour', () async {
      await move([250]);
      expect(types(), [AlertType.exit]);
      expect(state.isInZone(1), isFalse);
      await move([260]);
      await move([300]);
      expect(types(), [AlertType.exit]);

      await move([150]);
      expect(types(), [AlertType.exit, AlertType.entry]);
      expect(state.isInZone(1), isTrue);
      expect(state.unreadAlerts, 1); // le retour n'est qu'une information
      expect(notifications.shown, [
        'Rex est sorti de sa zone',
        'Rex est revenu dans sa zone',
      ]);
      expect(notifications.asked, isTrue);
    });

    test("notifications coupées : l'alerte reste dans l'app", () async {
      await state.setNotificationsEnabled(false);
      await move([250]);
      expect(types(), [AlertType.exit]);
      expect(notifications.shown, isEmpty);
    });

    test("l'imprécision du GPS ne déclenche rien", () async {
      for (final m in [195.0, 210.0, 198.0, 215.0, 190.0]) {
        await move([m]);
      }
      expect(state.alerts, isEmpty);
      // Une fois sorti, il faut vraiment rentrer
      await move([230]);
      await move([210]);
      expect(types(), [AlertType.exit]);
    });

    test('une absence rattrapée ne notifie que la situation actuelle', () async {
      await move([250, 100, 260, 100, 100]);
      expect(state.alerts, hasLength(4));
      expect(notifications.shown, isEmpty);
    });

    test('changer ou supprimer la zone', () async {
      await move([100]);
      await state.setZone(1, const Zone(lat: 48.7450, lon: -3.42, radius: 50));
      expect(types(), [AlertType.exit]);
      await state.removeZone(1);
      expect(state.isInZone(1), isNull);
      await move([900]);
      expect(state.alerts, hasLength(1));
    });

    test('alertes et état survivent à un redémarrage', () async {
      await move([250]);
      final other = AppState(repository);
      addTearDown(other.dispose);
      await other.login('simon@test.fr', 'secret');
      expect(other.alerts.single.type, AlertType.exit);
      expect(other.isInZone(1), isFalse);
      repository.next = [at(280)];
      await other.refresh();
      expect(other.alerts, hasLength(1));
    });

    test("l'historique est limité à 200 alertes", () async {
      for (var i = 0; i < 110; i++) {
        await move([250, 100]);
      }
      expect(state.alerts, hasLength(200));
    });
  });

  test("le premier historique n'est ni notifié ni à lire", () async {
    addTearDown(() => state.dispose());
    repository.next = [at(0), at(250), at(0), at(250)];
    await state.login('simon@test.fr', 'secret');
    await pumpEventQueue();
    expect(state.alerts, hasLength(3));
    expect(state.unreadAlerts, 0);
    expect(notifications.shown, isEmpty);
  });

  Future<void> openApp(WidgetTester tester) =>
      pumpApp(tester, repository, state, at(0));

  testWidgets("page Alertes : compteur, ouverture sur la carte, suppression", (
    tester,
  ) async {
    await openApp(tester);
    await move([250]);
    await move([100]);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(Badge, '1'), findsOneWidget);

    await tester.tap(find.text('Alerte'));
    await tester.pumpAndSettle();
    expect(find.text('Rex est revenu dans sa zone'), findsOneWidget);
    expect(find.textContaining('Non lue'), findsOneWidget);

    final exit = state.alerts.first.position;
    await tester.tap(find.text('Rex est sorti de sa zone'));
    await tester.pumpAndSettle();
    final camera = MapCamera.of(tester.element(find.byType(MarkerLayer)));
    expect(camera.center.latitude, closeTo(exit.lat, 1e-6));
    expect(find.text(formatDate(exit.date)), findsOneWidget);
    expect(state.unreadAlerts, 0);

    await tester.tap(find.text('Alerte'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '🐈 Mina'));
    await tester.pumpAndSettle();
    expect(find.text('Aucune alerte.'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Tous'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Supprimer').first);
    await tester.pumpAndSettle();
    expect(state.alerts, hasLength(1));
    await tester.tap(find.byTooltip('Tout supprimer'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(state.alerts, isEmpty);
  });

  testWidgets('éditeur : centre, rayon et enregistrement', (tester) async {
    await openApp(tester);
    state.selectAnimal(1);
    await tester.tap(find.byIcon(Icons.map));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Zone'));
    await tester.pumpAndSettle();
    expect(find.text('Rayon : 200 m'), findsOneWidget);

    final map = tester.getRect(find.byType(FlutterMap));
    await tester.tapAt(map.center + const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tapAt(tester.getCenter(find.byType(Slider)));
    await tester.pumpAndSettle();
    expect(find.text('Rayon : 510 m'), findsOneWidget);
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    final zone = state.zoneOf(1)!;
    expect(zone.radius, closeTo(510, 0.1));
    expect(zone.lon, greaterThan(-3.42));
    expect((await repository.load()).zones[1]!.radius, closeTo(510, 0.1));

    await tester.tap(find.widgetWithText(FilledButton, 'Zone'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Supprimer'));
    await tester.pumpAndSettle();
    expect(state.zoneOf(1), isNull);
  });
}

/// Ouvre l'app déjà connectée, avec Rex au centre de sa zone.
Future<void> pumpApp(
  WidgetTester tester,
  ScriptedRepository repository,
  AppState state,
  Position first,
) async {
  repository.next = [first];
  await state.login('simon@test.fr', 'secret');
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => NavigationProvider()),
        ChangeNotifierProvider(create: (_) => state),
      ],
      child: const MaterialApp(home: MyHomePage()),
    ),
  );
  await tester.pumpAndSettle();
}
