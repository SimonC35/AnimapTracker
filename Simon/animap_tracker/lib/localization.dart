// File English / French
import 'package:animap_tracker/locales/brz.dart';
import 'package:animap_tracker/locales/en.dart';
import 'package:animap_tracker/locales/fr.dart';

class AppLocalization {
  AppLocalization({required this.lang});

  String lang = "en";

  static final _localizedValues = <String, Map<String, String>>{
    'en': EnLang().locales,
    'fr': FrLang().locales,
    'bzh': BzhLang().locales,
  };

  static const names = {
    'fr': 'Français',
    'en': 'English',
    'bzh': 'Brezhoneg',
  };

  static List<String> languages() => _localizedValues.keys.toList();

  /// Langue suivante : français -> anglais -> breton -> français.
  static String next(String lang) =>
      const {'fr': 'en', 'en': 'bzh', 'bzh': 'fr'}[lang] ?? 'fr';

  String translation(String key) {
    return _localizedValues[lang]![key] ?? key;
  }
}
