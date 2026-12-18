import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/map_page.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';

import 'fake_tiles.dart';

void main() {
  late AppState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FakeTiles.broken = false;
    testTileProvider = FakeTiles.new;
    state = AppState(DemoRepository(random: Random(1)));
  });

  Future<void> openMap(WidgetTester tester, {bool login = true}) async {
    if (login) await state.login('simon@test.fr', 'secret');
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => state,
        child: const MaterialApp(home: MapPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  int trackLength(WidgetTester tester) => tester
      .widget<PolylineLayer>(find.byType(PolylineLayer))
      .polylines
      .single
      .points
      .length;

  int zones(WidgetTester tester) => tester
      .widget<CircleLayer>(find.byType(CircleLayer).first)
      .circles
      .length;

  MapCamera camera(WidgetTester tester) =>
      MapCamera.of(tester.element(find.byType(MarkerLayer)));

  testWidgets('tous les animaux, leurs zones et les mentions légales', (
    tester,
  ) async {
    await openMap(tester);
    for (final emoji in ['🐕', '🐈', '🐇']) {
      expect(find.text(emoji), findsOneWidget);
    }
    expect(zones(tester), 3);
    expect(find.byType(PolylineLayer), findsNothing);
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
  });

  testWidgets("changer d'animal déplace la carte, avec trajet et zone", (
    tester,
  ) async {
    await openMap(tester);
    for (final (id, name) in [(1, '🐕 Rex'), (3, '🐇 Flocon')]) {
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      final last = state.positionsOf(id).last;
      expect(zones(tester), 1);
      expect(trackLength(tester), greaterThan(10));
      final bounds = camera(tester).visibleBounds;
      expect(last.lat, inInclusiveRange(bounds.south, bounds.north));
      expect(last.lon, inInclusiveRange(bounds.west, bounds.east));
    }
  });

  testWidgets('la période allonge le trajet', (tester) async {
    await openMap(tester);
    await tester.tap(find.text('🐕'));
    await tester.pumpAndSettle();
    final oneHour = trackLength(tester);
    await tester.tap(find.text('6 h'));
    await tester.pumpAndSettle();
    final sixHours = trackLength(tester);
    await tester.tap(find.text('24 h'));
    await tester.pumpAndSettle();
    expect(oneHour, lessThan(sixHours));
    expect(sixHours, lessThan(trackLength(tester)));
  });

  testWidgets('un appui sur un point montre sa date et ses coordonnées', (
    tester,
  ) async {
    await openMap(tester);
    await tester.tap(find.text('🐕 Rex'));
    await tester.pumpAndSettle();

    final first = tester
        .widget<PolylineLayer>(find.byType(PolylineLayer))
        .polylines
        .single
        .points
        .first;
    final offset = camera(tester).latLngToScreenOffset(first);
    await tester.tapAt(tester.getTopLeft(find.byType(FlutterMap)) + offset);
    await tester.pumpAndSettle(const Duration(milliseconds: 300));

    final position = state
        .positionsOf(1)
        .firstWhere((p) => p.lat == first.latitude);
    expect(find.text(formatDate(position.date)), findsOneWidget);
    expect(find.textContaining(position.lat.toStringAsFixed(5)), findsOneWidget);

    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.text(formatDate(position.date)), findsNothing);
  });

  testWidgets('le direct allonge le trajet sans bouger la carte', (
    tester,
  ) async {
    await openMap(tester);
    await tester.tap(find.text('🐕 Rex'));
    await tester.pumpAndSettle();
    final center = camera(tester).center;
    final last = state.positionsOf(1).last;

    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(state.positionsOf(1).last, isNot(same(last)));
    expect(camera(tester).center, center);
  });

  testWidgets('sans Internet, un message propose de réessayer', (tester) async {
    FakeTiles.broken = true;
    await openMap(tester);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNotNull); // images illisibles, voulues ici
    expect(find.textContaining('Fond de carte incomplet'), findsOneWidget);

    FakeTiles.broken = false;
    await tester.tap(find.text('Réessayer'));
    await tester.pumpAndSettle();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Fond de carte incomplet'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('sans position, la carte le dit', (tester) async {
    await openMap(tester, login: false);
    expect(find.text('Aucune position pour le moment.'), findsOneWidget);
  });
}
