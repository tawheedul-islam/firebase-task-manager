
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
  FlutterLocalNotificationsPlugin();

  static const String _channelId = 'task_manager_channel';
  static const String _channelName = 'Task Manager Notifications';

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

    // Request Android notification permission
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.requestNotificationsPermission();
  }

  // Initialize device timezone
  Future<void> _initializeTimezone() async {
    tz.initializeTimeZones();

    final timezoneInfo =
    await FlutterTimezone.getLocalTimezone();

    tz.setLocalLocation(
      tz.getLocation(timezoneInfo.identifier),
    );

    debugPrint('Device timezone: ${timezoneInfo.identifier}');
  }

  // Generate a stable notification ID from task ID
  int _notificationId(String taskId) {
    int hash = 0;

    for (final code in taskId.codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }

    return hash;
  }

  // Show immediate local notification
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Task Manager updates and reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    const details = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.show(
      id: DateTime.now().millisecondsSinceEpoch % 2147483647,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  // Schedule a task reminder
  Future<void> scheduleTaskReminder({
    required String taskId,
    required String title,
    required DateTime reminderDateTime,
  }) async {
    if (!reminderDateTime.isAfter(DateTime.now())) {
      throw Exception('Reminder time must be in the future.');
    }

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    // Check exact alarm permission
    bool canScheduleExact =
        await androidPlugin?.canScheduleExactNotifications() ?? false;

    if (!canScheduleExact) {
      await androidPlugin?.requestExactAlarmsPermission();

      canScheduleExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
    }

    final scheduleMode = canScheduleExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    final scheduledDate = tz.TZDateTime.from(
      reminderDateTime,
      tz.local,
    );

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Task deadline reminders',
      importance: Importance.max,
      priority: Priority.high,
    );

    const notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    await _localNotifications.zonedSchedule(
      id: _notificationId(taskId),
      title: 'Task Reminder',
      body: 'Time to complete: $title',
      scheduledDate: scheduledDate,
      notificationDetails: notificationDetails,
      androidScheduleMode: scheduleMode,
      payload: taskId,
    );

    debugPrint('Reminder scheduled for: $scheduledDate');
  }

  // Cancel a task reminder
  Future<void> cancelTaskReminder(String taskId) async {
    await _localNotifications.cancel(
      id: _notificationId(taskId),
    );

    debugPrint('Reminder cancelled for task: $taskId');
  }

  // Initialize all notification services
  Future<void> initialize() async {
    await _initializeLocalNotifications();

    await _initializeTimezone();

    // Request Firebase notification permission
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint(
      'FCM permission: ${settings.authorizationStatus}',
    );

    // Get FCM token
    final token = await _messaging.getToken();

    debugPrint('FCM TOKEN: $token');

    // Foreground FCM messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint('Foreground message received!');

      final title = message.notification?.title ??
          message.data['title']?.toString() ??
          'TaskFlow';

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
