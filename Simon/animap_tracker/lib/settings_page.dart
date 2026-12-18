import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/app_state.dart';
import 'package:animap_tracker/main.dart';
import 'package:animap_tracker/theme.dart';

import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/first_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final navigation = context.read<NavigationProvider>();
    final state = context.read<AppState>();

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.settings, size: 80, color: AppColors.greenIcon),
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => state.changeLang(AppLocalization.next(state.lang)),
            child: Text(context.tr("changeLanguage")),
          ),
          SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              state.logout();
              Navigator.pushAndRemoveUntil(context,
                MaterialPageRoute(builder: (context) => FirstPage()),
                (route) => false,
              );
              navigation.changeTab(0);
            },
            child: Text(context.tr("_logout")),
          ),
        ],
      ),
    );
  }
}
