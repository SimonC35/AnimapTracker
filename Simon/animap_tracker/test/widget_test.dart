import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

import 'package:animap_tracker/account_page.dart';
import 'package:animap_tracker/config.dart';
import 'package:animap_tracker/demo_data.dart';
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
    SharedPreferences.setMockInitialValues({});
    lang = 'fr';
    apiUrl = 'http://serveur.test:8000';
    loadedHtml = null;
    loadedBaseUrl = null;
    rootBundle.clear(); // sinon map.html reste en cache d'un test à l'autre
    WebViewPlatform.instance = FakeWebViewPlatform();
  });

  Future<void> fillFields(WidgetTester tester) async {
    final fields = find.byType(TextField);
    for (var i = 0; i < fields.evaluate().length; i++) {
      await tester.enterText(fields.at(i), 'valeur$i');
    }
  }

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
    await fillFields(tester);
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
    expect(loadedHtml, contains('const demoPoints = null;'));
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

  testWidgets('en démo, la connexion ouvre la carte avec des points simulés', (
    tester,
  ) async {
    apiUrl = '';
    await tester.pumpWidget(app());
    await fillFields(tester);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();

    expect(find.byType(MyHomePage), findsOneWidget);
    expect(loadedHtml, contains('const demoPoints = [{"id_data":288'));
    expect(loadedHtml, isNot(contains('__DEMO_POINTS__')));
  });

  testWidgets("en démo, la création de compte ouvre l'app", (tester) async {
    apiUrl = '';
    await tester.pumpWidget(app());
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    await fillFields(tester);
    await tester.tap(find.widgetWithText(ElevatedButton, 'Créer un compte'));
    await tester.pumpAndSettle();

    expect(find.byType(MyHomePage), findsOneWidget);
  });

  test('les points simulés vont du plus récent au plus ancien', () {
    final now = DateTime.utc(2025, 6, 1, 12);
    final points = demoPoints(now: now);

    expect(points, hasLength(288));
    expect(points.first['date'], '2025-06-01T12:00:00.000Z');
    expect(points[1]['date'], '2025-06-01T11:55:00.000Z');
    for (final point in points) {
      final [lon, lat] = point['location']['coordinates'] as List<double>;
      expect(lat, closeTo(48.745, 0.005));
      expect(lon, closeTo(-3.42, 0.007));
    }
  });

  testWidgets('une inscription refusée affiche une erreur', (tester) async {
    await tester.pumpWidget(app());
    await tester.tap(find.text('Créer un compte'));
    await tester.pumpAndSettle();
    await submit(tester, 'Créer un compte', 400);

    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.textContaining('Création du compte impossible'), findsOneWidget);
  });

  for (final page in ['connexion', 'inscription']) {
    testWidgets('clavier ouvert, la page $page reste utilisable', (
      tester,
    ) async {
      apiUrl = '';
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app());
      if (page == 'inscription') {
        await tester.tap(find.text('Créer un compte'));
      }
      await tester.pumpAndSettle();

      await tester.tap(find.byType(TextField).last);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isTrue);

      tester.view.viewInsets = const FakeViewPadding(bottom: 320);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull); // aucun débordement

      final button = find.byType(ElevatedButton).last;
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(tester.getRect(button).bottom, lessThanOrEqualTo(320));
    });
  }

  testWidgets('des champs vides sont refusés, même en démo', (tester) async {
    apiUrl = '';
    await tester.pumpWidget(app());
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    expect(find.text('Remplissez tous les champs.'), findsOneWidget);

    // Le message déjà affiché suit la langue
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Fill in all the fields.'), findsOneWidget);

    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Create account'));
    await tester.pumpAndSettle();
    expect(find.text('Fill in all the fields.'), findsOneWidget);
    expect(find.byType(MyHomePage), findsNothing);
  });

  testWidgets('retour impossible vers la connexion, puis déconnexion', (
    tester,
  ) async {
    apiUrl = '';
    await tester.pumpWidget(app());
    await fillFields(tester);
    await tester.tap(find.text('Se connecter'));
    await tester.pumpAndSettle();
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    expect(navigator.canPop(), isFalse);

    await tester.tap(find.text('Paramètre'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Se déconnecter'));
    await tester.pumpAndSettle();
    expect(find.byType(MyHomePage), findsNothing);
    expect(find.text('Se connecter'), findsOneWidget);
    expect(navigator.canPop(), isFalse);
  });

  test('la langue choisie est relue au démarrage', () async {
    await changeLang('bzh');
    lang = 'fr';
    await loadLang();
    expect(lang, 'bzh');

    SharedPreferences.setMockInitialValues({'lang': 'inconnue'});
    lang = 'fr';
    await loadLang();
    expect(lang, 'fr');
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
      'changeLanguage', '_logout', '_errorEmpty', '_errorLogin',
      '_errorRegister', '_errorNetwork',
    ];
    for (final l in AppLocalization.languages()) {
      for (final key in keys) {
        expect(AppLocalization(lang: l).translation(key), isNot(key));
      }
    }
  });
}
