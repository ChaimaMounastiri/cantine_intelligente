import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const DarwinInitializationSettings iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _plugin.initialize(initSettings);

    // FCM background handler
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // FCM foreground
    FirebaseMessaging.onMessage.listen((message) {
      final notification = message.notification;
      if (notification != null) {
        showNotification(
          title: notification.title ?? 'CantineRFID',
          body: notification.body ?? '',
        );
      }
    });

    // Demander permission
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  static Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
    // Géré automatiquement par FCM en arrière-plan
  }

  /// Affiche une notification locale
  static Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'cantine_rfid_channel',
      'CantineRFID Notifications',
      importance: Importance.high,
      priority: Priority.high,
    );
    NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: const DarwinNotificationDetails(),
    );
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  /// Notification de solde insuffisant
  static Future<void> notifyLowBalance(double balance) async {
    await showNotification(
      title: '⚠️ Solde insuffisant',
      body: 'Votre solde est de ${balance.toStringAsFixed(2)} DT. Rechargez votre compte.',
    );
  }

  /// Rappel de réservation avant midi
  static Future<void> scheduleMenuReminder() async {
    // Planifier à 11h30 chaque jour
    // (nécessite le package timezone + androidScheduleMode)
    // Implémentation simplifiée ici
    await showNotification(
      title: '🍱 N\'oubliez pas de réserver !',
      body: 'Le menu du jour est disponible. Réservez avant 12h.',
    );
  }
}
