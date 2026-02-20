import '../models/ctf_event.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import 'dart:io' show Platform;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  NotificationService._internal();

  static const String _remindersKey = 'event_reminders';

  // Initialize the service
  Future<void> initialize() async {
    // Initialize timezone
    tz_data.initializeTimeZones();

    // Initialize notification settings
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestSoundPermission: true,
          requestBadgePermission: true,
          requestAlertPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Request notification permission for Android 13+
    if (Platform.isAndroid) {
      await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  // Request notification permissions
  Future<bool> requestPermissions() async {
    // For Android, permissions are requested during initialization
    // iOS permissions need explicit request
    if (Platform.isIOS) {
      final bool? result = await _flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      return result ?? false;
    }

    // For Android 13+, request permission
    if (Platform.isAndroid) {
      final bool? result =
          await _flutterLocalNotificationsPlugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission();
      return result ?? false;
    }

    return true;
  }

  // Schedule a notification for an event
  Future<void> scheduleEventReminder(
    CTFEvent event, {
    int minutesBefore = 60,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final reminders = prefs.getStringList(_remindersKey) ?? [];

    if (!reminders.contains(event.id.toString())) {
      reminders.add(event.id.toString());
      await prefs.setStringList(_remindersKey, reminders);

      // Calculate notification time
      final scheduledDate = event.startTime.subtract(
        Duration(minutes: minutesBefore),
      );

      // Only schedule if the time is in the future
      if (scheduledDate.isAfter(DateTime.now())) {
        await _flutterLocalNotificationsPlugin.zonedSchedule(
          event.id,
          'Reminder: ${event.title}',
          'Starting in $minutesBefore minutes',
          tz.TZDateTime.from(scheduledDate, tz.local),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'ctf_reminders',
              'CTF Reminders',
              channelDescription: 'Notifications for CTF events',
              importance: Importance.high,
              priority: Priority.high,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        );
      }
    }
  }

  // Show an immediate test notification
  Future<void> showTestNotification() async {
    // Make sure to request permissions first
    await requestPermissions();

    // Show immediate notification
    await _flutterLocalNotificationsPlugin.show(
      0, // Notification ID
      'Test Notification',
      'This is a test notification from CTF Events',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'test_channel',
          'Test Notifications',
          channelDescription: 'Channel for test notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }

  // Cancel a scheduled notification
  Future<void> cancelEventReminder(int eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final reminders = prefs.getStringList(_remindersKey) ?? [];

    if (reminders.contains(eventId.toString())) {
      reminders.remove(eventId.toString());
      await prefs.setStringList(_remindersKey, reminders);
      await _flutterLocalNotificationsPlugin.cancel(eventId);
    }
  }

  // Cancel all scheduled notifications
  Future<void> cancelAllReminders() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_remindersKey, []);
    await _flutterLocalNotificationsPlugin.cancelAll();
  }

  // Check if a reminder is scheduled for an event
  Future<bool> isReminderSet(int eventId) async {
    final prefs = await SharedPreferences.getInstance();
    final reminders = prefs.getStringList(_remindersKey) ?? [];
    return reminders.contains(eventId.toString());
  }
}
