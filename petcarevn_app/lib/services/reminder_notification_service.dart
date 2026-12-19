import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/pet_models.dart';

/// Schedules real OS local notifications for upcoming pet care reminders.
///
/// Safe to instantiate in widget tests and desktop platforms where the
/// notification plugin channel is unavailable.
class ReminderNotificationService {
  ReminderNotificationService._();

  static final ReminderNotificationService instance =
      ReminderNotificationService._();

  static const String _channelId = 'petcare_reminders';
  static const String _channelName = 'Nhắc lịch tiêm & chăm sóc';
  static const String _channelDescription =
      'Thông báo nhắc hẹn tiêm phòng, tẩy giun và tái khám cho thú cưng.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _available = false;
  final Set<String> _notifiedTodayKeys = {};

  bool get _isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> ensureInitialized() async {
    if (_initialized) return _available;
    _initialized = true;

    if (!_isSupportedPlatform) {
      _available = false;
      return false;
    }

    try {
      tz_data.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));

      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _plugin.initialize(
        const InitializationSettings(android: androidInit, iOS: iosInit),
      );

      final androidImpl = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidImpl?.requestNotificationsPermission();

      _available = true;
    } catch (_) {
      _available = false;
    }
    return _available;
  }

  Future<int> syncReminders({
    required List<CareReminder> reminders,
    required List<PetProfile> pets,
    required bool remind7DaysBefore,
    required bool remind3DaysBefore,
  }) async {
    if (!await ensureInitialized()) return 0;

    try {
      await _plugin.cancelAll();

      if (!remind7DaysBefore && !remind3DaysBefore) return 0;

      final petNameById = <String, String>{
        for (final p in pets) p.id: p.name,
      };
      final nowLocal = tz.TZDateTime.now(tz.local);
      var scheduledCount = 0;

      final details = const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDescription,
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      for (final reminder in reminders) {
        if (reminder.isCompleted) continue;
        final petName = petNameById[reminder.petId] ?? 'bé cưng';
        final due = reminder.dueDate;
        final baseId = reminder.id.hashCode.abs() % 1000000;

        if (remind7DaysBefore) {
          final target7 = tz.TZDateTime(
            tz.local,
            due.year,
            due.month,
            due.day,
            8,
            0,
          ).subtract(const Duration(days: 7));
          if (target7.isAfter(nowLocal)) {
            await _plugin.zonedSchedule(
              baseId * 10 + 7,
              'Còn 7 ngày: ${reminder.title}',
              'Nhắc lịch cho $petName vào ngày ${due.day}/${due.month}/${due.year}. Hãy đặt lịch phòng khám nhé!',
              target7,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
            scheduledCount++;
          }
        }

        if (remind3DaysBefore) {
          final target3 = tz.TZDateTime(
            tz.local,
            due.year,
            due.month,
            due.day,
            8,
            0,
          ).subtract(const Duration(days: 3));
          if (target3.isAfter(nowLocal)) {
            await _plugin.zonedSchedule(
              baseId * 10 + 3,
              'Sắp đến hạn (3 ngày): ${reminder.title}',
              'Đừng quên lịch chăm sóc của $petName vào ngày ${due.day}/${due.month}/${due.year}.',
              target3,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
            scheduledCount++;
          }

          final target0 = tz.TZDateTime(
            tz.local,
            due.year,
            due.month,
            due.day,
            8,
            0,
          );
          final isDueToday = due.year == nowLocal.year &&
              due.month == nowLocal.month &&
              due.day == nowLocal.day;

          if (target0.isAfter(nowLocal)) {
            await _plugin.zonedSchedule(
              baseId * 10,
              'Hôm nay đến hẹn: ${reminder.title}',
              'Hôm nay là lịch của $petName. Mở PetCare VN để xem chi tiết & đánh dấu hoàn thành.',
              target0,
              details,
              androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
            scheduledCount++;
          } else if (isDueToday) {
            final dedupKey =
                '${reminder.id}_${nowLocal.year}-${nowLocal.month}-${nowLocal.day}';
            if (_notifiedTodayKeys.add(dedupKey)) {
              await _plugin.show(
                baseId * 10,
                'Hôm nay đến hẹn: ${reminder.title}',
                'Hôm nay (${due.day}/${due.month}/${due.year}) là lịch tái khám/tiêm của $petName. Mở PetCare VN để kiểm tra nhé!',
                details,
              );
              scheduledCount++;
            }
          }
        }
      }

      return scheduledCount;
    } catch (_) {
      return 0;
    }
  }

  Future<bool> showTestNotification({int scheduledCount = 0}) async {
    if (!await ensureInitialized()) return false;

    try {
      await _plugin.show(
        999999,
        'PetCare VN • Thông báo đã bật',
        scheduledCount > 0
            ? 'Đang lên lịch $scheduledCount thông báo nhắc hẹn tiêm & tái khám cho thú cưng của bạn.'
            : 'Thiết bị đã sẵn sàng nhận thông báo nhắc trước 7 ngày, 3 ngày và đúng ngày hẹn.',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            _channelName,
            channelDescription: _channelDescription,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }
}
