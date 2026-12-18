import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'package:animap_tracker/theme.dart';

/// Notifications du téléphone. Elles ne partent que quand l'app tourne.
abstract class Notifications {
  /// [onTap] reçoit l'identifiant de l'alerte touchée.
  Future<void> init(void Function(int alertId) onTap);
  Future<void> askPermission();

  /// Une nouvelle notification d'un animal remplace la précédente.
  Future<void> show({
    required int animalId,
    required int alertId,
    required String channel,
    required String title,
    required String body,
  });
}

class PhoneNotifications implements Notifications {
  final _plugin = FlutterLocalNotificationsPlugin();

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Future<void> init(void Function(int alertId) onTap) async {
    if (!_supported) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        // L'autorisation est demandée plus tard, à la connexion
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestSoundPermission: false,
          requestBadgePermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = int.tryParse(response.payload ?? '');
        if (id != null) onTap(id);
      },
    );
  }

  /// Nécessaire sur iPhone, et à partir d'Android 13.
  @override
  Future<void> askPermission() async {
    if (!_supported) return;
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, sound: true);
  }

  @override
  Future<void> show({
    required int animalId,
    required int alertId,
    required String channel,
    required String title,
    required String body,
  }) async {
    if (!_supported) return;
    await _plugin.show(
      id: animalId,
      title: title,
      body: body,
      payload: '$alertId',
      notificationDetails: NotificationDetails(
        iOS: const DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          'alerts',
          channel,
          color: AppColors.green,
          largeIcon: const DrawableResourceAndroidBitmap('notification_logo'),
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}
