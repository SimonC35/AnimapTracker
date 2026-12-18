/// Adresse du serveur Django, modifiable au lancement :
/// flutter run --dart-define=API_URL=http://192.168.1.10:8000
const String apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://172.20.14.7:8000',
);

/// Ouvre l'application sans serveur, pour une démonstration :
/// flutter run --dart-define=DEMO=true
const bool demoMode = bool.fromEnvironment('DEMO');
