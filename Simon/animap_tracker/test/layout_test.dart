import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/account_page.dart';
import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/first_page.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/osm.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/zone_page.dart';

import 'fake_tiles.dart';

/// Chaque page, sur chaque taille d'écran : rien ne doit déborder.
void main() {
  const screens = {
    'petit téléphone': Size(320, 568),
    'téléphone couché': Size(640, 360),
    'tablette': Size(1280, 800),
  };

  for (final MapEntry(key: name, value: size) in screens.entries) {
    for (final text in [1.0, 1.6]) {
      for (final lang in ['fr', 'en', 'bzh']) {
        testWidgets('$name, texte x$text, $lang', (tester) async {
          SharedPreferences.setMockInitialValues({});
          FakeTiles.broken = false;
          testTileProvider = FakeTiles.new;
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = size;
          addTearDown(tester.view.reset);

          final state = AppState(DemoRepository(random: Random(1)));
          addTearDown(state.dispose);
          await state.login('simon@test.fr', 'secret');
          await state.changeLang(lang);
          state.selectAnimal(1);
          final navigation = NavigationProvider();
          addTearDown(navigation.dispose);

          Future<void> check(String page, Widget widget) async {
            await tester.pumpWidget(
              MultiProvider(
                providers: [
                  ChangeNotifierProvider.value(value: navigation),
                  ChangeNotifierProvider.value(value: state),
                ],
                child: MaterialApp(
                  key: ValueKey(page),
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(text)),
                    child: child!,
                  ),
                  home: widget,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: page);
          }

          await check('connexion', const FirstPage());
          await check('inscription', const AccountPage());
          await check('zone', ZonePage(state.animals.first));
          for (var tab = 0; tab < 5; tab++) {
            navigation.changeTab(tab);
            await check('onglet $tab', const MyHomePage());
          }
          state.logout(); // arrête le direct
        });
      }
    }
  }
}
