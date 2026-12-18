import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/password.dart';
import 'package:animap_tracker/repository.dart';

import 'fake_tiles.dart';

void main() {
  late AppState state;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FakeTiles.broken = false;
    testTileProvider = FakeTiles.new;
    state = AppState(DemoRepository(random: Random(1)));
  });

  test('empreinte conforme au vecteur de test officiel PBKDF2', () {
    String hex(List<int> bytes) =>
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    expect(
      hex(hashPassword('password', utf8.encode('salt'), iterations: 2)),
      'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
    );
  });

  test('un mot de passe choisi est ensuite exigé', () async {
    final repository = DemoRepository();
    final refused = throwsA(
      isA<DataException>().having((e) => e.messageKey, 'clé', '_errorLogin'),
    );
    // Simple connexion : tout est accepté
    await repository.login('a@b.fr', 'un');
    await repository.login('a@b.fr', 'deux');

    await expectLater(
      repository.changePassword('un', 'trois'),
      throwsA(isA<DataException>()),
    );
    await repository.changePassword('deux', 'trois');
    await expectLater(repository.login('a@b.fr', 'deux'), refused);
    await repository.login('a@b.fr', 'trois');

    await repository.updateEmail('c@d.fr');
    await expectLater(repository.login('c@d.fr', 'deux'), refused);
    await repository.login('c@d.fr', 'trois');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('demo_password'), isNot(contains('trois')));
  });

  Future<void> openSettings(WidgetTester tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 900);
    addTearDown(tester.view.reset);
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
    await tester.tap(find.text('Paramètre'));
    await tester.pumpAndSettle();
  }

  Future<void> submit(WidgetTester tester, List<String> values) async {
    for (final (i, value) in values.indexed) {
      await tester.enterText(find.byType(TextField).at(i), value);
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Enregistrer'));
    await tester.pumpAndSettle();
  }

  testWidgets('un nom modifié reste après un redémarrage', (tester) async {
    await openSettings(tester);
    await tester.tap(find.text('simon@test.fr'));
    await tester.pumpAndSettle();
    await submit(tester, ['', 'simon@test.fr']);
    expect(find.text('Remplissez tous les champs.'), findsOneWidget);

    await submit(tester, ['Simon C', 'nouveau@test.fr']);
    expect(find.text('Simon C'), findsOneWidget);
    expect(find.text('Modification enregistrée.'), findsOneWidget);

    final other = AppState(DemoRepository());
    await other.login('nouveau@test.fr', 'secret');
    expect(other.account!.name, 'Simon C');
    other.dispose();
  });

  testWidgets("changer le mot de passe demande l'ancien", (tester) async {
    await openSettings(tester);
    await tester.tap(find.text('Changer le mot de passe'));
    await tester.pumpAndSettle();
    await submit(tester, ['faux', 'nouveau', 'nouveau']);
    expect(find.text("L'ancien mot de passe est incorrect."), findsOneWidget);
    await submit(tester, ['secret', 'nouveau', 'autre']);
    expect(find.textContaining('sont différents'), findsOneWidget);
    await submit(tester, ['secret', 'nouveau', 'nouveau']);
    expect(find.text('Modification enregistrée.'), findsOneWidget);
  });

  testWidgets('langue et notifications', (tester) async {
    await openSettings(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(state.notificationsEnabled, isFalse);
    expect((await DemoRepository().load()).notifications, isFalse);

    await tester.tap(find.text('Français'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English').last);
    await tester.pumpAndSettle();
    expect(find.text('Preferences'), findsOneWidget);
    expect(await DemoRepository().loadLang(), 'en');
  });

  testWidgets('réinitialiser garde le compte', (tester) async {
    await openSettings(tester);
    await state.renameAnimal(1, 'Médor');
    await state.removeAnimal(2);
    await tester.tap(find.text('Réinitialiser les données'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Réinitialiser les données'),
    );
    await tester.pumpAndSettle();
    expect(state.animals.map((a) => a.name), ['Rex', 'Mina', 'Flocon']);
    expect(state.positionsOf(2), isNotEmpty);
    expect(state.account!.email, 'simon@test.fr');
  });
}
