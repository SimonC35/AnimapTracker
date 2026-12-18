import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/map_page.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/repository.dart';

import 'fake_tiles.dart';

void main() {
  late AppState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FakeTiles.broken = false;
    MapPage.tileProvider = FakeTiles.new;
    state = AppState(DemoRepository(random: Random(1)));
  });

  Future<void> openList(WidgetTester tester) async {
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
    await tester.tap(find.text('Liste'));
    await tester.pumpAndSettle();
  }

  Future<void> menu(WidgetTester tester, String action) async {
    await tester.tap(
      find.byWidgetPredicate((w) => w is PopupMenuButton).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(action));
    await tester.pumpAndSettle();
  }

  /// Animaux enregistrés, comme après un redémarrage.
  Future<List<String>> savedNames() async => [
    for (final a in (await DemoRepository().load()).animals) a.name,
  ];

  testWidgets('chaque animal a son espèce et son état', (tester) async {
    await openList(tester);
    for (final text in ['Rex', 'Chien', 'Mina', 'Chat', 'Flocon', 'Lapin']) {
      expect(find.text(text), findsOneWidget);
    }
    // Le chat et le lapin ne sortent jamais
    expect(find.text('Dans la zone'), findsAtLeast(2));
    expect(find.textContaining('Dernière position :'), findsNWidgets(3));
  });

  testWidgets('un appui ouvre la carte du bon animal', (tester) async {
    await openList(tester);
    await tester.tap(find.text('Mina'));
    await tester.pumpAndSettle();
    expect(state.selectedAnimal!.name, 'Mina');
    final chip = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, '🐈 Mina'),
    );
    expect(chip.selected, isTrue);
  });

  testWidgets('la recherche ignore les majuscules', (tester) async {
    await openList(tester);
    await tester.enterText(find.byType(TextField), 'FLO');
    await tester.pumpAndSettle();
    expect(find.text('Flocon'), findsOneWidget);
    expect(find.text('Rex'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Aucun animal trouvé.'), findsOneWidget);
  });

  testWidgets('ajouter un animal, avec un nom obligatoire', (tester) async {
    await openList(tester);
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Enregistrer');
    await tester.enterText(find.byType(TextField).last, '   ');
    await tester.pump();
    expect(tester.widget<FilledButton>(save).onPressed, isNull);

    await tester.enterText(find.byType(TextField).last, ' Pompon ');
    await tester.tap(find.text('🐇 Lapin'));
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();

    final added = state.animals.last;
    expect((added.id, added.name, added.species), (4, 'Pompon', Species.rabbit));
    expect(state.positionsOf(4), isNotEmpty);
    expect(await savedNames(), contains('Pompon'));
  });

  testWidgets('renommer un animal', (tester) async {
    await openList(tester);
    await menu(tester, 'Renommer');
    await tester.enterText(find.byType(TextField).last, 'Médor');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Médor'), findsOneWidget);
    expect(await savedNames(), ['Médor', 'Mina', 'Flocon']);
  });

  testWidgets('supprimer demande une confirmation', (tester) async {
    await openList(tester);
    await menu(tester, 'Supprimer');
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(state.animals, hasLength(3));

    state.selectAnimal(1);
    await menu(tester, 'Supprimer');
    await tester.tap(find.widgetWithText(FilledButton, 'Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Rex'), findsNothing);
    expect(state.selectedAnimal, isNull);
    expect(state.zoneOf(1), isNull);
    expect(state.positionsOf(1), isEmpty);
    expect(await savedNames(), ['Mina', 'Flocon']);

    // Le numéro libéré resservira : c'est celui du collier côté serveur
    await state.addAnimal('Nouveau', Species.dog);
    expect(state.animals.last.id, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('ajout utilisable sur un petit écran, clavier ouvert', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 640);
    addTearDown(tester.view.reset);
    await openList(tester);
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final save = find.widgetWithText(FilledButton, 'Enregistrer');
    expect(tester.getRect(save).bottom, lessThanOrEqualTo(320));
  });
}
