import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';

import 'fake_tiles.dart';

void main() {
  final start = DateTime.utc(2026, 6, 1, 12);

  Position at(int minute, double meters) => Position(
    date: start.add(Duration(minutes: minute)),
    lat: 48 + meters / 111195,
    lon: -3,
  );

  test('distance et temps hors zone depuis une heure donnée', () {
    final track = [at(-5, 900), at(0, 0), at(5, 300), at(15, 150), at(20, 0)];
    const zone = Zone(lat: 48, lon: -3, radius: 200);
    final stats = trackStats(track, zone, start);
    expect(stats.distance, closeTo(600, 1));
    expect(stats.outside, const Duration(minutes: 10));
    expect(trackStats(track, null, start).outside, isNull);
    expect(trackStats([], zone, start).distance, 0);
  });

  test('distances et durées lisibles', () {
    expect(formatDistance(849.6, 'fr'), '850 m');
    expect(formatDistance(1240, 'fr'), '1,2 km');
    expect(formatDistance(1240, 'en'), '1.2 km');
    expect(formatDuration(const Duration(minutes: 12)), '12 min');
    expect(formatDuration(const Duration(minutes: 65)), '1 h 05');
  });

  group('page', () {
    late AppState state;
    late NavigationProvider navigation;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FakeTiles.broken = false;
      testTileProvider = FakeTiles.new;
      state = AppState(DemoRepository(random: Random(1)));
      navigation = NavigationProvider();
    });

    Future<void> openHome(WidgetTester tester, {double text = 1}) async {
      await state.login('simon@test.fr', 'secret');
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => navigation),
            ChangeNotifierProvider(create: (_) => state),
          ],
          child: MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(text)),
              child: child!,
            ),
            home: const MyHomePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    void bigScreen(WidgetTester tester) {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(400, 2000);
      addTearDown(tester.view.reset);
    }

    testWidgets('tous les widgets sont là', (tester) async {
      bigScreen(tester);
      await openHome(tester);
      expect(find.text('Données simulées'), findsOneWidget);
      expect(find.text('Mes animaux'), findsOneWidget);
      expect(find.textContaining('Dernières alertes'), findsOneWidget);
      expect(find.text("Aujourd'hui"), findsOneWidget);
      final markers = tester.widget<MarkerLayer>(find.byType(MarkerLayer));
      expect(markers.markers, hasLength(3));
    });

    testWidgets('chaque widget ouvre sa page', (tester) async {
      bigScreen(tester);
      await openHome(tester);
      state.selectAnimal(1);
      for (final (finder, tab) in [
        (find.byType(FlutterMap), 2),
        (find.text('Tout voir').at(1), 1),
        (find.text('Tout voir').at(2), 3),
      ]) {
        navigation.changeTab(0);
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getCenter(finder));
        await tester.pumpAndSettle();
        expect(navigation.currentIndex, tab);
      }
      expect(state.selectedAnimal, isNull); // la carte montre tout le monde
    });

    testWidgets('la mini-carte suit le direct', (tester) async {
      bigScreen(tester);
      await openHome(tester);
      List<Object> points() => [
        for (final m
            in tester.widget<MarkerLayer>(find.byType(MarkerLayer)).markers)
          m.point,
      ];
      final before = points();
      await tester.pump(const Duration(seconds: 11));
      await tester.pumpAndSettle();
      expect(points(), isNot(before));
    });

    testWidgets('sans animal, la page reste utilisable', (tester) async {
      bigScreen(tester);
      await openHome(tester);
      for (final id in [1, 2, 3]) {
        await state.removeAnimal(id);
      }
      await tester.pumpAndSettle();
      expect(find.text('Aucun animal. Ajoutez le premier !'), findsOneWidget);
      expect(find.text('Aucune alerte.'), findsOneWidget);
    });

    testWidgets('petit écran et grand texte, sur tous les onglets', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      await openHome(tester, text: 1.6);
      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      state.selectAnimal(1);
      for (var tab = 1; tab < 5; tab++) {
        navigation.changeTab(tab);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'onglet $tab');
      }
    });
  });
}
