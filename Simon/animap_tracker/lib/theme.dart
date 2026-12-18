import 'package:material_ui/material_ui.dart';

class AppColors {
  static const green = Color.fromARGB(255, 49, 122, 78);
  static const greenLight = Color.fromARGB(255, 111, 173, 110);
  static const greenIcon = Color.fromARGB(255, 66, 150, 101);
}

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green),
);
