import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:animap_tracker/localization.dart';
import 'package:animap_tracker/models.dart';
import 'package:animap_tracker/notifications.dart';
import 'package:animap_tracker/repository.dart';

/// État partagé par toutes les pages : langue, compte, animaux et positions.
class AppState extends ChangeNotifier {
  AppState(this._repository, {this._notifications});

  static const _maxAlerts = 200;

  final Repository _repository;
  final Notifications? _notifications;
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

  /// Alertes, de la plus ancienne à la plus récente.
  List<Alert> get alerts => List.unmodifiable(_data?.alerts ?? const []);
  Zone? zoneOf(int animalId) => _data?.zones[animalId];

  /// Positions d'un animal, la plus récente à la fin.
  List<Position> positionsOf(int animalId) =>
      List.unmodifiable(_data?.positions[animalId] ?? const []);

  int get unreadAlerts => alerts.where((a) => !a.read).length;

  /// Vrai dans la zone, faux dehors, null sans zone ou sans position.
  bool? isInZone(int animalId) =>
      zoneOf(animalId) == null || positionsOf(animalId).isEmpty
      ? null
      : !_data!.outside.contains(animalId);

  int? _selectedId;

  /// Animal affiché sur la carte, ou null pour les montrer tous.
  Animal? get selectedAnimal =>
      animals.where((a) => a.id == _selectedId).firstOrNull;

  void selectAnimal(int? id) {
    _selectedId = id;
    focus = null;
    _notify();
  }

  /// Endroit précis à montrer sur la carte. [focusCount] change à chaque
  /// demande, pour y revenir même si c'est deux fois le même.
  Position? focus;
  int focusCount = 0;

  /// Marque l'alerte comme lue et prépare la carte à l'endroit concerné.
  Future<void> openAlert(int alertId) async {
    final alert = alerts.where((a) => a.id == alertId).firstOrNull;
    if (alert == null) return;
    _selectedId = alert.animalId;
    focus = alert.position;
    focusCount++;
    await markRead({alertId});
  }

  Future<void> markRead(Set<int> ids) async {
    final data = _data;
    if (data == null) return;
    data.alerts = [
      for (final a in data.alerts) ids.contains(a.id) ? a.asRead() : a,
    ];
    await _changed(data);
  }

  Future<void> removeAlerts(Set<int> ids) async {
    final data = _data;
    if (data == null) return;
    data.alerts.removeWhere((a) => ids.contains(a.id));
    await _changed(data);
  }

  /// Enregistre la zone et vérifie tout de suite si l'animal y est.
  Future<void> setZone(int animalId, Zone zone) async {
    final data = _data;
    if (data == null) return;
    data.zones[animalId] = zone;
    data.outside.remove(animalId);
    final last = positionsOf(animalId).lastOrNull;
    if (last != null) _checkZone(data, animalId, [last]);
    await _changed(data);
  }

  Future<void> removeZone(int animalId) async {
    final data = _data;
    if (data == null) return;
    data.zones.remove(animalId);
    data.outside.remove(animalId);
    await _changed(data);
  }

  /// Crée une alerte à chaque sortie de zone et à chaque retour. Tant que
  /// l'animal reste dehors, il n'y en a pas d'autre.
  /// [history] : trajet du premier démarrage, déjà lu et sans notification.
  void _checkZone(
    AppData data,
    int animalId,
    List<Position> added, {
    bool history = false,
  }) {
    final zone = data.zones[animalId];
    if (zone == null) return;
    for (final position in added) {
      final wasOutside = data.outside.contains(animalId);
      final isOutside = zone.isOutside(position, wasOutside: wasOutside);
      if (isOutside == wasOutside) continue;

      isOutside ? data.outside.add(animalId) : data.outside.remove(animalId);
      final alert = Alert(
        id: data.alerts.fold(0, (id, a) => a.id > id ? a.id : id) + 1,
        animalId: animalId,
        type: isOutside ? AlertType.exit : AlertType.entry,
        position: position,
        // Un retour est une simple information, pas une alerte à traiter
        read: history || !isOutside,
      );
      data.alerts.add(alert);
      // Seulement pour la position actuelle, pas pour une absence rattrapée
      if (!history && identical(position, added.last)) _send(data, alert);
    }
    if (data.alerts.length > _maxAlerts) {
      data.alerts.sort((a, b) => a.position.date.compareTo(b.position.date));
      data.alerts.removeRange(0, data.alerts.length - _maxAlerts);
    }
  }

  void _send(AppData data, Alert alert) {
    final notifications = _notifications;
    if (notifications == null || !data.notifications) return;
    final texts = AppLocalization(lang: lang);
    final name = data.animals.firstWhere((a) => a.id == alert.animalId).name;
    unawaited(
      notifications
          .show(
            animalId: alert.animalId,
            alertId: alert.id,
            channel: texts.translation('_alerts'),
            title: '$name ${texts.translation(alertKey(alert.type))}',
            body: texts.translation('_openMap'),
          )
          // L'alerte reste visible dans l'app si la notification échoue
          .catchError((Object e) => debugPrint('Notification : $e')),
    );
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
    data.outside.remove(id);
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

  bool get canEditAccount => _repository.canEditAccount;

  Future<void> updateAccount(String name, String email) async {
    final data = _data;
    if (data == null) return;
    await _repository.updateEmail(email);
    data.account = Account(name: name, email: email);
    await _changed(data);
  }

  Future<void> changePassword(String oldPassword, String newPassword) =>
      _repository.changePassword(oldPassword, newPassword);

  bool get notificationsEnabled => _data?.notifications ?? true;

  Future<void> setNotificationsEnabled(bool enabled) async {
    final data = _data;
    if (data == null) return;
    data.notifications = enabled;
    if (enabled) _askPermission();
    await _changed(data);
  }

  void _askPermission() => unawaited(
    _notifications?.askPermission().catchError(
      (Object e) => debugPrint('Notifications : $e'),
    ),
  );

  /// Retrouve les animaux de départ. Le compte et les réglages sont gardés.
  Future<void> resetData() async {
    final data = _data;
    if (data == null) return;
    final initial = _repository.initialData();
    data
      ..animals = initial.animals
      ..zones = initial.zones
      ..alerts = initial.alerts
      ..outside = initial.outside
      ..positions = initial.positions;
    _selectedId = null;
    focus = null;
    await _changed(data);
    await refresh();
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
    if (data.notifications) _askPermission();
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
        _checkZone(data, animal.id, added, history: known.isEmpty);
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

/// Clé de traduction : « Rex » + « est sorti de sa zone ».
String alertKey(AlertType type) =>
    type == AlertType.exit ? '_alertExit' : '_alertEntry';
