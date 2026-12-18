import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Other file .dart
import 'package:animap_tracker/home.dart';
import 'package:animap_tracker/list_page.dart';
import 'package:animap_tracker/map_page.dart';
import 'package:animap_tracker/alert_page.dart';
import 'package:animap_tracker/settings_page.dart';
import 'package:animap_tracker/first_page.dart';

// For Language Anglais / Français
import 'package:animap_tracker/localization.dart';

// Global language variable
String lang = "fr";

/// Relit la langue enregistrée sur le téléphone.
Future<void> loadLang() async {
  final prefs = await SharedPreferences.getInstance();
  final saved = prefs.getString('lang');
  if (AppLocalization.languages().contains(saved)) lang = saved!;
}

/// Change la langue et l'enregistre pour le prochain démarrage.
Future<void> changeLang(String newLang) async {
  lang = newLang;
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString('lang', newLang);
}

// Initialisation du Provider
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLang();
  runApp(
    ChangeNotifierProvider(
      create: (context) => NavigationProvider(),
      child: MyApp(),
    ),
  );
}

class NavigationProvider extends ChangeNotifier {
  int _currentIndex = 0;

  int get currentIndex => _currentIndex;

  void changeTab(int index) {
    _currentIndex = index;
    notifyListeners();
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Animap Tracker',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color.fromARGB(255, 49, 122, 78)),
      ),
      routes: {
        '/': (context) => FirstPage(lang),
        '/Home': (context) => Home(lang),
        '/ListPage': (context) => ListPage(lang),
        '/MapPage': (context) => MapPage(),
        '/AlertPage': (context) => AlertPage(lang),
        '/SettingsPage': (context) => SettingsPage(),
      },
    );
  }
}

class MyHomePage extends StatelessWidget {
  const MyHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    int currentIndex = context.watch<NavigationProvider>().currentIndex;

    return Scaffold(
      body: IndexedStack(
        index: currentIndex,
        children: [
          Home(lang), 
          ListPage(lang), 
          MapPage(), 
          AlertPage(lang), 
          SettingsPage()
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home, size: 35),
            label: AppLocalization(lang: lang).translation("_home"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.dehaze, size: 35),
            label: AppLocalization(lang: lang).translation("_list"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map, size: 35),
            label: AppLocalization(lang: lang).translation("_map"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications, size: 35),
            label: AppLocalization(lang: lang).translation("_alert"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings, size: 35),
            label: AppLocalization(lang: lang).translation("_setting"),
          ),
        ],
        selectedItemColor: const Color.fromARGB(255, 128, 38, 180),
        unselectedItemColor: const Color.fromARGB(255, 62, 167, 185),
        showUnselectedLabels: true,
        currentIndex: currentIndex,
        onTap: (index) {
          context.read<NavigationProvider>().changeTab(index);
        },
      ),
    );
  }
}
