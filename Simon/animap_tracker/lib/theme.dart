import 'package:material_ui/material_ui.dart';

import 'package:animap_tracker/models.dart';

class AppColors {
  static const green = Color.fromARGB(255, 49, 122, 78);
  static const greenLight = Color.fromARGB(255, 111, 173, 110);
  static const greenIcon = Color.fromARGB(255, 66, 150, 101);
}

final appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.green),
);

/// Couleur d'un animal sur la carte, toujours la même.
Color animalColor(int animalId) {
  const colors = [
    Color(0xFFD9480F),
    Color(0xFF1971C2),
    Color(0xFF7B2CBF),
    Color(0xFFC2255C),
    Color(0xFF087F5B),
  ];
  return colors[(animalId - 1) % colors.length];
}

String speciesEmoji(Species species) => switch (species) {
  Species.dog => '🐕',
  Species.cat => '🐈',
  Species.rabbit => '🐇',
  Species.other => '🐾',
};

/// Date et heure du téléphone : 18/12/2026 14:05.
String formatDate(DateTime date) {
  final d = date.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} '
      '${two(d.hour)}:${two(d.minute)}';
}

/// Clé de traduction du nom de l'espèce.
String speciesKey(Species species) => '_${species.name}';

/// 850 m, puis 1,2 km (ou 1.2 km en anglais).
String formatDistance(double meters, String lang) {
  if (meters < 1000) return '${meters.round()} m';
  final km = (meters / 1000).toStringAsFixed(1);
  return '${lang == 'en' ? km : km.replaceAll('.', ',')} km';
}

/// 12 min, puis 1 h 05.
String formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  if (minutes < 60) return '$minutes min';
  return '${minutes ~/ 60} h ${(minutes % 60).toString().padLeft(2, '0')}';
}
