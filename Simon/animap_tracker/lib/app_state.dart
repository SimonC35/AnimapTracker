import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/repository.dart';

/// État partagé par toutes les pages : langue, compte, animaux et positions.
class AppState extends ChangeNotifier {
  AppState(this._repository);

  final Repository _repository;
  AppData? _data;
  Timer? _timer;
  bool _refreshing = false;
  bool _disposed = false;

  String _lang = 'fr';
  String get lang => _lang;

  /// Vrai quand les dernières positions n'ont pas pu être récupérées.
  bool offline = false;

  Account? get account => _data?.account;
  List<Animal> get animals => List.unmodifiable(_data?.animals ?? const []);
  List<Alert> get alerts => List.unmodifiable(_data?.alerts ?? const []);
  Zone? zoneOf(int animalId) => _data?.zones[animalId];

  /// Positions d'un animal, la plus récente à la fin.
  List<Position> positionsOf(int animalId) =>
      List.unmodifiable(_data?.positions[animalId] ?? const []);

  /// Vrai dans la zone, faux dehors, null sans zone ou sans position.
  bool? isInZone(int animalId) {
    final position = positionsOf(animalId).lastOrNull;
    return position == null ? null : zoneOf(animalId)?.contains(position);
  }

  int? _selectedId;

  /// Animal affiché sur la carte, ou null pour les montrer tous.
  Animal? get selectedAnimal =>
      animals.where((a) => a.id == _selectedId).firstOrNull;

  void selectAnimal(int? id) {
    _selectedId = id;
    _notify();
  }

  Future<void> addAnimal(String name, Species species) async {
    final data = _data;
    if (data == null) return;
    // Plus petit numéro libre : le collier du serveur est toujours le 1
    var id = 1;
    while (data.animals.any((a) => a.id == id)) {
      id++;
    }
    data.animals.add(Animal(id: id, name: name, species: species));
    await _changed(data);
    await refresh();
  }

  Future<void> renameAnimal(int id, String name) async {
    final data = _data;
    if (data == null) return;
    data.animals = [
      for (final a in data.animals)
        a.id == id ? Animal(id: id, name: name, species: a.species) : a,
    ];
    await _changed(data);
  }

  /// Supprime aussi la zone, le trajet et les alertes de l'animal.
  Future<void> removeAnimal(int id) async {
    final data = _data;
    if (data == null) return;
    data.animals.removeWhere((a) => a.id == id);
    data.zones.remove(id);
    data.positions.remove(id);
    data.alerts.removeWhere((a) => a.animalId == id);
    await _changed(data);
  }

  Future<void> _changed(AppData data) async {
    _notify();
    await _repository.save(data);
  }

  Future<void> loadLang() async {
    final saved = await _repository.loadLang();
    if (AppLocalization.languages().contains(saved)) _lang = saved!;
    _notify();
  }

  Future<void> changeLang(String lang) async {
    _lang = lang;
    _notify();
    await _repository.saveLang(lang);
  }

  Future<void> login(String email, String password) async {
    await _repository.login(email, password);
    await _open((saved) {
      if (saved?.email == email) return saved!;
      return Account(name: email.split('@').first, email: email);
    });
  }

  Future<void> register(String name, String email, String password) async {
    await _repository.register(name, email, password);
    await _open((_) => Account(name: name, email: email));
  }

  void logout() {
    _timer?.cancel();
    _timer = null;
  }

  /// Charge les données puis suit les animaux en direct.
  Future<void> _open(Account Function(Account? saved) account) async {
    final data = _data ??= await _repository.load();
    data.account = account(data.account);
    await _repository.save(data);
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer.periodic(_repository.refreshInterval, (_) => refresh());
    _notify();
    unawaited(refresh());
  }

  /// Ajoute les nouvelles positions et oublie celles de plus de 24 heures.
  Future<void> refresh() async {
    final data = _data;
    if (data == null || _refreshing) return;
    _refreshing = true;
    try {
      for (final animal in [...data.animals]) {
        final known = data.positions[animal.id] ?? const <Position>[];
        final added = await _repository.newPositions(animal, known);
        if (added.isEmpty || !data.animals.any((a) => a.id == animal.id)) {
          continue;
        }
        final limit = added.last.date.subtract(const Duration(hours: 24));
        data.positions[animal.id] = [
          for (final p in [...known, ...added])
            if (!p.date.isBefore(limit)) p,
        ];
      }
      offline = false;
      await _repository.save(data);
    } on DataException {
      offline = true;
    } finally {
      _refreshing = false;
    }
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }
}

extension Translation on BuildContext {
  /// Texte dans la langue choisie. À utiliser dans build : la page est
  /// redessinée quand la langue change.
  String tr(String key) {
    final lang = select<AppState, String>((state) => state.lang);
    return AppLocalization(lang: lang).translation(key);
  }
}
