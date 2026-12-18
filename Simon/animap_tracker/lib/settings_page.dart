import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

// Main Class => global var (lang)
import 'package:animap_tracker/main.dart';

// For Language Anglais / Français
import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/first_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final navigation = context.read<NavigationProvider>();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.settings, size: 80, color: const Color.fromARGB(255, 66, 150, 101)),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              changeLang(AppLocalization.next(lang));
              navigation.changeTab(4); // redessine les onglets
            },
            child: Text(AppLocalization(lang: lang).translation("changeLanguage")),
          ),
          SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              Navigator.pushAndRemoveUntil(context,
                MaterialPageRoute(builder: (context) => FirstPage(lang)),
                (route) => false,
              );
              navigation.changeTab(0);
            },
            child: Text(AppLocalization(lang: lang).translation("_logout")),
          ),
        ],
      ),
    );
  }
}
