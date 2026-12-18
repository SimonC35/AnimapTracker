/// Adresse du serveur Django, à indiquer au lancement ou à la compilation :
/// flutter run --dart-define=API_URL=http://192.168.1.10:8000
///
/// Sans adresse, l'application fonctionne seule avec des données simulées.
String apiUrl = const String.fromEnvironment('API_URL');

bool get demoMode => apiUrl.isEmpty;
