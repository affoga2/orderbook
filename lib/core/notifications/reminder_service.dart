import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../features/schedule/domain/order_details.dart';
import '../format.dart';

/// Keeps the phone's scheduled notifications in step with the orders.
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void> _queue = Future.value();

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Returns the order to open when a tapped reminder started the app.
  Future<int?> init(void Function(int orderId) onTap) async {
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        final id = int.tryParse(response.payload ?? '');
        if (id != null) onTap(id);
      },
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp != true) return null;
    return int.tryParse(launch?.notificationResponse?.payload ?? '');
  }

  /// Asks once for permission; false when the user has turned reminders off.
  Future<bool> requestPermission() async =>
      await _android?.requestNotificationsPermission() ?? true;

  /// Replaces everything scheduled with what [orders] need, one run at a time.
  Future<void> sync(List<OrderDetails> orders) => _queue = _queue.then((_) async {
        try {
          await _reschedule(orders);
        } catch (e, stack) {
          FlutterError.reportError(FlutterErrorDetails(exception: e, stack: stack));
        }
      });

  Future<void> _reschedule(List<OrderDetails> orders) async {
    await _plugin.cancelAllPendingNotifications();
    // shortcut: next 200 only as Android caps alarms at 500, rest are added on later app opens
    final planned = plannedReminders(orders, DateTime.now(), formatDayTime).take(200);
    if (planned.isEmpty) return;
    final exact = await _android?.canScheduleExactNotifications() ?? false;
    for (final r in planned) {
      try {
        await _schedule(r, exact);
      } on PlatformException {
        await _schedule(r, false);
      }
    }
  }

  Future<void> _schedule(PlannedReminder r, bool exact) => _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        payload: '${r.orderId}',
        // An exact moment, so UTC is right whatever the phone's time zone is.
        scheduledDate: tz.TZDateTime.from(r.at, tz.UTC),
        androidScheduleMode: exact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(android: r.isDue ? _dueAlarm : _reminder),
      );

  static const _reminder = AndroidNotificationDetails(
    'order_reminders',
    'Order reminders',
    channelDescription: 'Reminders before a pickup or delivery',
    importance: Importance.high,
    priority: Priority.high,
  );

  /// Rings with the phone's own alarm sound, at alarm volume.
  static final _dueAlarm = AndroidNotificationDetails(
    'order_due',
    'Order due alarm',
    channelDescription: 'Rings when a pickup or delivery is due',
    importance: Importance.max,
    priority: Priority.max,
    category: AndroidNotificationCategory.alarm,
    sound: const UriAndroidNotificationSound('content://settings/system/alarm_alert'),
    audioAttributesUsage: AudioAttributesUsage.alarm,
    // Android's FLAG_INSISTENT: keeps ringing until the alert is opened or swiped away.
    additionalFlags: Int32List.fromList([4]),
  );
}

final reminderServiceProvider = Provider((ref) => ReminderService());
