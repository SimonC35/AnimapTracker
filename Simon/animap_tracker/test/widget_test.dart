import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:animap_tracker/account_page.dart';
import 'package:animap_tracker/config.dart';
import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/main.dart';

String? loadedHtml;
String? loadedBaseUrl;

class FakeWebViewPlatform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => FakeController(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) => FakeWebViewWidget(params);
}

class FakeController extends PlatformWebViewController {
  FakeController(super.params) : super.implementation();

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    loadedHtml = html;
    loadedBaseUrl = baseUrl;
  }
}

class FakeWebViewWidget extends PlatformWebViewWidget {
  FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox();
}

Widget app() => ChangeNotifierProvider(
  create: (_) => NavigationProvider(),
  child: const MyApp(),
);

void main() {
  setUp(() {
    lang = 'fr';
    loadedHtml = null;
    loadedBaseUrl = null;
    rootBundle.clear(); // sinon map.html reste en cache d'un test à l'autre
    WebViewPlatform.instance = FakeWebViewPlatform();
  });

  /// Remplit le formulaire, appuie sur [button] et répond [status].
  Future<http.Request> submit(
    WidgetTester tester,
    String button,
    int status,
  ) async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response('{}', status);
    });
    final fields = find.byType(TextField);
    for (var i = 0; i < fields.evaluate().length; i++) {
      await tester.enterText(fields.at(i), 'valeur$i');
    }
    await http.runWithClient(() async {
      await tester.tap(find.widgetWithText(ElevatedButton, button));
      await tester.pumpAndSettle();
    }, () => client);
    return sent;
  }

  testWidgets('une connexion refusée reste sur la page', (tester) async {
    await tester.pumpWidget(app());
    final request = await submit(tester, 'Se connecter', 401);

    expect(request.url.toString(), '$apiUrl/api/login/');
    expect(jsonDecode(request.body), {
      'email': 'valeur0',
      'password': 'valeur1',
    });
    expect(find.text('Identifiants incorrects.'), findsOneWidget);
    expect(find.byType(MyHomePage), findsNothing);
  });

  testWidgets("une connexion acceptée ouvre l'app et la carte", (tester) async {
    await tester.pumpWidget(app());
    await submit(tester, 'Se connecter', 200);

    expect(find.byType(MyHomePage), findsOneWidget);
    expect(loadedHtml, contains('$apiUrl/api/gps-data/last/'));
    expect(loadedHtml, isNot(contains('__API_URL__')));
    expect(loadedBaseUrl, '$apiUrl/');
  });

  testWidgets("un compte créé (201) ouvre l'app", (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    final request = await submit(tester, 'Créer un compte', 201);

    expect(request.url.toString(), '$apiUrl/api/register/');
    expect(find.byType(MyHomePage), findsOneWidget);
  });

  testWidgets('une inscription refusée affiche une erreur', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    await submit(tester, 'Créer un compte', 400);

    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.textContaining('Création du compte impossible'), findsOneWidget);
  });

  testWidgets('le bouton de langue parcourt les trois langues', (tester) async {
    await tester.pumpWidget(app());
    for (final next in ['English', 'Brezhoneg', 'Français']) {
      await tester.tap(find.text(next));
      await tester.pump();
    }
    expect(lang, 'fr');
  });

  test('chaque langue a tous les textes', () {
    const keys = [
      '_user', '_mail', '_pass', '_home', '_list', '_map', '_alert',
      '_setting', '_login', '_account', '_listText', '_alertText',
      'changeLanguage',
    ];
    for (final l in AppLocalization.languages()) {
      for (final key in keys) {
        expect(AppLocalization(lang: l).translation(key), isNot(key));
      }
    }
  });
}
