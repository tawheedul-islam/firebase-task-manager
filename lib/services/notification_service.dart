
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  // Initialize local notifications
  Future<void> _initializeLocalNotifications() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint('Local notification clicked!');
        debugPrint('Payload: ${response.payload}');
      },
    );
  }

  // Show local notification
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      'task_manager_channel',
      'Task Manager Notifications',
      channelDescription: 'Task Manager updates',
      importance: Importance.max,
      priority: Priority.high,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title: title,
      body: body,
      notificationDetails: notificationDetails,
      payload: payload,
    );
  }

  // Initialize all notification services
  Future<void> initialize() async {
    await _initializeLocalNotifications();

    // Request notification permission
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      'Notification permission: ${settings.authorizationStatus}',
    );

    // Get FCM token
    final token = await _messaging.getToken();

    debugPrint('FCM TOKEN: $token');

    // Foreground FCM messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Foreground message received!');

      final title = message.notification?.title ??
          message.data['title']?.toString() ??
          'Task Manager';

      final body = message.notification?.body ??
          message.data['body']?.toString() ??
          'You have a new notification';

      showLocalNotification(
        title: title,
        body: body,
        payload: message.data['taskId']?.toString(),
      );
    });

    // Background notification tapped
    FirebaseMessaging.onMessageOpenedApp.listen(
          (RemoteMessage message) {
        debugPrint('Background notification clicked!');
        debugPrint('Data: ${message.data}');
      },
    );

    // Terminated app notification tapped
    final initialMessage =
    await _messaging.getInitialMessage();

    if (initialMessage != null) {
      debugPrint('App opened from terminated state!');
      debugPrint('Data: ${initialMessage.data}');
    }
  }
}

// Background message handler
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
    ) async {
  debugPrint('Background message received!');
  debugPrint('Data: ${message.data}');
}
