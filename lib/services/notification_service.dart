import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../models/medication.dart';
import '../models/appointment_model.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    // Default local timezone, could be updated based on device
    tz.setLocalLocation(tz.getLocation('America/New_York')); 

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const DarwinInitializationSettings initializationSettingsIOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsIOS,
    );

    await _flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        // App opened from notification. Handled gracefully by MVP approach
      },
    );
  }

  Future<void> scheduleMedicationNotification(Medication med) async {
    for (int i = 0; i < med.specificTimes.length; i++) {
      final timeStr = med.specificTimes[i];
      final parts = timeStr.split(':');
      if (parts.length != 2) continue;
      
      final hour = int.tryParse(parts[0]) ?? 8;
      final minute = int.tryParse(parts[1]) ?? 0;

      final now = tz.TZDateTime.now(tz.local);
      tz.TZDateTime scheduledDate = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      
      if (scheduledDate.isBefore(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 1));
      }

      int notificationId = med.id.hashCode + i;

      await _flutterLocalNotificationsPlugin.zonedSchedule(
        notificationId,
        'Time for your medication!',
        'Please take ${med.dosage} of ${med.name}.',
        scheduledDate,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'medication_channel',
            'Medication Reminders',
            channelDescription: 'High priority alerts for taking medications',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // Repeat daily at this time
      );
    }
  }

  Future<void> cancelMedicationNotifications(String medicationId) async {
    // A more robust implementation would track notification IDs per medication ID.
    // For MVP, we use the hashcode base. This cancels the first few possible slots.
    for (int i = 0; i < 5; i++) {
      await _flutterLocalNotificationsPlugin.cancel(medicationId.hashCode + i);
    }
  }

  Future<void> scheduleAppointmentNotification(AppointmentModel appointment) async {
    final now = tz.TZDateTime.now(tz.local);
    final aptTime = tz.TZDateTime.from(appointment.dateTime, tz.local);

    // 24 hours before
    final time24h = aptTime.subtract(const Duration(hours: 24));
    if (time24h.isAfter(now)) {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        appointment.id.hashCode + 1000, // offset to avoid collision
        'Upcoming Doctor Appointment',
        'You have an appointment: ${appointment.title} tomorrow at ${aptTime.hour}:${aptTime.minute.toString().padLeft(2, '0')}.',
        time24h,
        const NotificationDetails(
          android: AndroidNotificationDetails('appointment_channel', 'Appointments', importance: Importance.max, priority: Priority.high),
          iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }

    // 1 hour before
    final time1h = aptTime.subtract(const Duration(hours: 1));
    if (time1h.isAfter(now)) {
      await _flutterLocalNotificationsPlugin.zonedSchedule(
        appointment.id.hashCode + 2000,
        'Appointment Reminder',
        'Your appointment: ${appointment.title} is in 1 hour!',
        time1h,
        const NotificationDetails(
          android: AndroidNotificationDetails('appointment_channel', 'Appointments', importance: Importance.max, priority: Priority.high),
          iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
        ),
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      );
    }
  }
}
