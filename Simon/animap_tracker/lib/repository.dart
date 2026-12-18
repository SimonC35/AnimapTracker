import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:animap_tracker/config.dart';
import 'package:animap_tracker/demo_data.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/password.dart';

/// Erreur à montrer à l'utilisateur : [messageKey] est une clé de traduction.
class DataException implements Exception {
  const DataException(this.messageKey);

  final String messageKey;
}

/// Tout ce que l'application conserve d'un démarrage à l'autre.
class AppData {
  AppData({
    this.account,
    required this.animals,
    required this.zones,
    required this.alerts,
    required this.outside,
    required this.positions,
    this.notifications = true,
  });

  Account? account;
  List<Animal> animals;
  Map<int, Zone> zones; // par identifiant d'animal
  List<Alert> alerts; // la plus récente à la fin
  Set<int> outside; // animaux actuellement sortis de leur zone
  Map<int, List<Position>> positions; // par animal, la plus récente à la fin
  bool notifications;
}

/// Accès aux données. Les pages ne savent pas d'où elles viennent.
abstract class Repository {
  factory Repository() => demoMode ? DemoRepository() : ApiRepository();

  /// Temps entre deux recherches de nouvelles positions.
  Duration get refreshInterval;

  Future<String?> loadLang();
  Future<void> saveLang(String lang);

  Future<AppData> load();

  /// Animaux et zones de départ, sans compte ni historique.
  AppData initialData();
  Future<void> save(AppData data);

  /// Lèvent une [DataException] en cas de refus.
  Future<void> login(String email, String password);
  Future<void> register(String name, String email, String password);

  /// Faux quand le serveur ne sait pas encore modifier un compte.
  bool get canEditAccount;
  Future<void> updateEmail(String email);
  Future<void> changePassword(String oldPassword, String newPassword);

  /// Positions plus récentes que celles de [known], la plus récente à la fin.
  Future<List<Position>> newPositions(Animal animal, List<Position> known);
}

/// Sauvegarde sur le téléphone, commune à la démo et au serveur.
abstract class _LocalStorage implements Repository {
  /// Sépare les données simulées des vraies.
  String get prefix;
  List<Animal> get defaultAnimals;
  Map<int, Zone> get defaultZones;

  @override
  Future<String?> loadLang() async =>
      (await SharedPreferences.getInstance()).getString('lang');

  @override
  Future<void> saveLang(String lang) async {
    await (await SharedPreferences.getInstance()).setString('lang', lang);
  }

  @override
  AppData initialData() => AppData(
    animals: [...defaultAnimals],
    zones: {...defaultZones},
    alerts: [],
    outside: {},
    positions: {},
  );

  @override
  Future<AppData> load() async {
    final prefs = await SharedPreferences.getInstance();

    /// Donnée absente ou illisible : on repart de la valeur par défaut.
    T read<T>(String key, T Function(dynamic json) parse, T fallback) {
      final saved = prefs.getString('${prefix}_$key');
      if (saved == null) return fallback;
      try {
        return parse(jsonDecode(saved));
      } catch (_) {
        return fallback;
      }
    }

    final initial = initialData();
    return AppData(
      account: read('account', (json) => Account.fromJson(json), null),
      animals: read(
        'animals',
        (json) => [for (final a in json as List) Animal.fromJson(a)],
        initial.animals,
      ),
      zones: read(
        'zones',
        (json) => {
          for (final e in (json as Map<String, dynamic>).entries)
            int.parse(e.key): Zone.fromJson(e.value),
        },
        initial.zones,
      ),
      alerts: read(
        'alerts',
        (json) => [for (final a in json as List) Alert.fromJson(a)],
        [],
      ),
      notifications: read('notifications', (json) => json as bool, true),
      outside: read('outside', (json) => {...(json as List).cast<int>()}, {}),
      positions: read(
        'positions',
        (json) => {
          for (final e in (json as Map<String, dynamic>).entries)
            int.parse(e.key): [
              for (final p in e.value as List) Position.fromJson(p),
            ],
        },
        {},
      ),
    );
  }

  @override
  Future<void> save(AppData data) async {
    // Encodé avant toute attente : les données peuvent changer entre-temps
    final values = {
      if (data.account != null) 'account': jsonEncode(data.account),
      'animals': jsonEncode(data.animals),
      'zones': jsonEncode({
        for (final e in data.zones.entries) '${e.key}': e.value,
      }),
      'alerts': jsonEncode(data.alerts),
      'outside': jsonEncode([...data.outside]),
      'notifications': jsonEncode(data.notifications),
      'positions': jsonEncode({
        for (final e in data.positions.entries) '${e.key}': e.value,
      }),
    };
    final prefs = await SharedPreferences.getInstance();
    for (final e in values.entries) {
      await prefs.setString('${prefix}_${e.key}', e.value);
    }
  }
}

/// Données simulées, sans serveur.
class DemoRepository extends _LocalStorage {
  DemoRepository({Random? random, DateTime Function()? now})
    : _random = random ?? Random(),
      _now = now ?? DateTime.now;

  final Random _random;
  final DateTime Function() _now;

  @override
  String get prefix => 'demo';
  @override
  List<Animal> get defaultAnimals => demoAnimals;
  @override
  Map<int, Zone> get defaultZones => demoZones;
  @override
  Duration get refreshInterval => const Duration(seconds: 10);

  static const _passwordKey = 'demo_password';

  /// Empreinte du mot de passe, jamais le mot de passe lui-même. [chosen] est
  /// vrai s'il a été choisi à l'inscription ou dans les paramètres.
  Future<void> _savePassword(String email, String password, bool chosen) async {
    final salt = newSalt();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _passwordKey,
      jsonEncode({
        'email': email,
        'salt': base64Encode(salt),
        'hash': base64Encode(hashPassword(password, salt)),
        'chosen': chosen,
      }),
    );
  }

  Future<({String email, bool chosen, bool Function(String) matches})?>
  _savedPassword() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final json = jsonDecode(prefs.getString(_passwordKey)!);
      final salt = base64Decode(json['salt'] as String);
      final hash = json['hash'] as String;
      return (
        email: json['email'] as String,
        chosen: json['chosen'] as bool,
        matches: (String password) =>
            base64Encode(hashPassword(password, salt)) == hash,
      );
    } catch (_) {
      return null; // absente ou illisible
    }
  }

  /// La démo accepte toute saisie, sauf un mauvais mot de passe pour un compte
  /// dont le mot de passe a été choisi.
  @override
  Future<void> login(String email, String password) async {
    final saved = await _savedPassword();
    final chosen = saved != null && saved.email == email && saved.chosen;
    if (chosen && !saved.matches(password)) {
      throw const DataException('_errorLogin');
    }
    if (!chosen) await _savePassword(email, password, false);
  }

  @override
  Future<void> register(String name, String email, String password) =>
      _savePassword(email, password, true);

  @override
  bool get canEditAccount => true;

  @override
  Future<void> updateEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_passwordKey);
    if (saved == null) return;
    await prefs.setString(
      _passwordKey,
      jsonEncode({...jsonDecode(saved) as Map<String, dynamic>, 'email': email}),
    );
  }

  @override
  Future<void> changePassword(String oldPassword, String newPassword) async {
    final saved = await _savedPassword();
    if (saved == null || !saved.matches(oldPassword)) {
      throw const DataException('_errorOldPassword');
    }
    await _savePassword(saved.email, newPassword, true);
  }

  @override
  Future<List<Position>> newPositions(
    Animal animal,
    List<Position> known,
  ) async => newDemoPositions(animal.species, known, _now().toUtc(), _random);
}

/// Serveur Django. Il ne connaît qu'un seul collier et pas les animaux :
/// les animaux, les zones et les alertes restent sur le téléphone.
class ApiRepository extends _LocalStorage {
  @override
  String get prefix => 'api';
  @override
  List<Animal> get defaultAnimals => const [
    Animal(id: 1, name: 'Animap', species: Species.other),
  ];
  @override
  Map<int, Zone> get defaultZones => const {};
  @override
  Duration get refreshInterval => const Duration(minutes: 1);

  static const _timeout = Duration(seconds: 10);

  Future<int> _post(String path, Map<String, String> body) async {
    try {
      final response = await http
          .post(
            Uri.parse('$apiUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(_timeout);
      return response.statusCode;
    } catch (_) {
      throw const DataException('_errorNetwork');
    }
  }

  @override
  Future<void> login(String email, String password) async {
    final status = await _post('/api/login/', {
      'email': email,
      'password': password,
    });
    if (status != 200) throw const DataException('_errorLogin');
  }

  @override
  Future<void> register(String name, String email, String password) async {
    final status = await _post('/api/register/', {
      'name': name,
      'email': email,
      'password': password,
    });
    if (status != 201) throw const DataException('_errorRegister');
  }

  // Le serveur n'a pas encore de route pour modifier un compte
  @override
  bool get canEditAccount => false;
  @override
  Future<void> updateEmail(String email) =>
      throw UnsupportedError('Modification du compte');
  @override
  Future<void> changePassword(String oldPassword, String newPassword) =>
      throw UnsupportedError('Modification du compte');

  @override
  Future<List<Position>> newPositions(
    Animal animal,
    List<Position> known,
  ) async {
    if (animal.id != defaultAnimals.first.id) return [];
    try {
      final response = await http
          .get(Uri.parse('$apiUrl/api/gps-data/last/288/'))
          .timeout(_timeout);
      if (response.statusCode != 200) {
        throw const DataException('_errorNetwork');
      }
      // Le serveur renvoie la plus récente en premier
      final positions = [
        for (final p in jsonDecode(response.body) as List) Position.fromApi(p),
      ].reversed;
      return [
        for (final p in positions)
          if (known.isEmpty || p.date.isAfter(known.last.date)) p,
      ];
    } catch (_) {
      throw const DataException('_errorNetwork');
    }
  }
}
