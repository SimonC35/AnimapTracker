import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

// Other file .dart
import 'package:animap_tracker/home.dart';
import 'package:animap_tracker/list_page.dart';
import 'package:animap_tracker/map_page.dart';
import 'package:animap_tracker/alert_page.dart';
import 'package:animap_tracker/settings_page.dart';
import 'package:animap_tracker/first_page.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/repository.dart';
import 'package:animap_tracker/theme.dart';

// Initialisation du Provider
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState(Repository());
  await state.loadLang();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => NavigationProvider()),
        ChangeNotifierProvider(create: (context) => state),
      ],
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
      theme: appTheme,
      routes: {
        '/': (context) => FirstPage(),
        '/Home': (context) => Home(),
        '/ListPage': (context) => ListPage(),
        '/MapPage': (context) => MapPage(),
        '/AlertPage': (context) => AlertPage(),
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
          Home(), 
          ListPage(), 
          MapPage(), 
          AlertPage(), 
          SettingsPage()
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.home, size: 35),
            label: context.tr("_home"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.dehaze, size: 35),
            label: context.tr("_list"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map, size: 35),
            label: context.tr("_map"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.notifications, size: 35),
            label: context.tr("_alert"),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings, size: 35),
            label: context.tr("_setting"),
          ),
        ],
        selectedItemColor: AppColors.green,
        unselectedItemColor: Colors.grey.shade600,
        showUnselectedLabels: true,
        currentIndex: currentIndex,
        onTap: (index) {
          context.read<NavigationProvider>().changeTab(index);
        },
      ),
    );
  }
}
