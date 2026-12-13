import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

class NotificationDiagnostics {
  final bool notificationsEnabled;
  final bool exactAlarmsEnabled;
  final int pendingCount;

  const NotificationDiagnostics({
    required this.notificationsEnabled,
    required this.exactAlarmsEnabled,
    required this.pendingCount,
  });
}

class NotificationService {
  static const _taskRemindersKey = 'notif_task_reminders_enabled';
  static const _preReminderMinutesKey = 'notif_pre_reminder_minutes';
  static const _dailySummaryKey = 'notif_daily_summary_enabled';
  static const _dailyHourKey = 'notif_daily_summary_hour';
  static const _dailyMinuteKey = 'notif_daily_summary_minute';
  static const _scheduledIdsKey = 'notif_scheduled_task_ids';

  static const _dailySummaryId = 999001;
  static const _testNotificationId = 999002;
  static const _scheduledTestId = 999003;

  /// -1 = تلقائي حسب مدة المهمة | 0 = معطّل | >0 = دقائق ثابتة قبل الموعد
  static const int preReminderAuto = -1;
  static const int preReminderOff = 0;

  static const _tasksChannel = AndroidNotificationDetails(
    'vault_task_reminders',
    'مواعيد المهام',
    channelDescription: 'تنبيهات عند حلول موعد إنجاز المهام',
    importance: Importance.max,
    priority: Priority.high,
  );

  static const _summaryChannel = AndroidNotificationDetails(
    'vault_daily_summary',
    'الملخص اليومي',
    channelDescription: 'تذكير يومي بعدد المهام المتبقية',
    importance: Importance.high,
    priority: Priority.high,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final SharedPreferences _prefs;
  bool _initialized = false;

  NotificationService(this._prefs, [FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  bool get taskRemindersEnabled => _prefs.getBool(_taskRemindersKey) ?? true;
  int get preReminderMinutes =>
      _prefs.getInt(_preReminderMinutesKey) ?? preReminderAuto;
  bool get dailySummaryEnabled => _prefs.getBool(_dailySummaryKey) ?? true;
  int get dailyHour => _prefs.getInt(_dailyHourKey) ?? 20;
  int get dailyMinute => _prefs.getInt(_dailyMinuteKey) ?? 0;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    _configureLocalTimezone();

    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );

    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  void _configureLocalTimezone() {
    final localOffset = DateTime.now().timeZoneOffset;
    for (final location in tz.timeZoneDatabase.locations.values) {
      if (location.currentTimeZone.offset == localOffset) {
        tz.setLocalLocation(location);
        return;
      }
    }
    tz.setLocalLocation(tz.UTC);
  }

  Future<bool> requestPermissions() async {
    await init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return true;

    final granted = await android.requestNotificationsPermission();
    final canExact = await android.canScheduleExactNotifications() ?? false;
    if (!canExact) {
      await android.requestExactAlarmsPermission();
    }
    return granted ?? true;
  }

  Future<NotificationDiagnostics> getDiagnostics() async {
    await init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    final notifEnabled = await android?.areNotificationsEnabled() ?? true;
    final exactEnabled = await android?.canScheduleExactNotifications() ?? true;
    final pending = await _plugin.pendingNotificationRequests();

    return NotificationDiagnostics(
      notificationsEnabled: notifEnabled,
      exactAlarmsEnabled: exactEnabled,
      pendingCount: pending.length,
    );
  }

  Future<void> updateSettings({
    bool? taskReminders,
    int? preReminderMinutes,
    bool? dailySummary,
    int? hour,
    int? minute,
    required List<TaskEntity> currentTasks,
  }) async {
    if (taskReminders != null) {
      await _prefs.setBool(_taskRemindersKey, taskReminders);
    }
    if (preReminderMinutes != null) {
      await _prefs.setInt(_preReminderMinutesKey, preReminderMinutes);
    }
    if (dailySummary != null) {
      await _prefs.setBool(_dailySummaryKey, dailySummary);
    }
    if (hour != null) await _prefs.setInt(_dailyHourKey, hour);
    if (minute != null) await _prefs.setInt(_dailyMinuteKey, minute);

    await syncTasks(currentTasks);
  }

  Future<void> syncTasks(List<TaskEntity> allTasks) async {
    try {
      await init();

      final previousIds = (_prefs.getStringList(_scheduledIdsKey) ?? const [])
          .map(int.tryParse)
          .whereType<int>()
          .toSet();

      final rootTasks = allTasks.where((t) => t.parentTaskId == null).toList();
      final activeRootTasks = rootTasks.where((t) => !t.isCompleted).toList();

      final nextIds = <int>{};
      final now = DateTime.now();

      if (taskRemindersEnabled) {
        for (final task in activeRootTasks) {
          final due = task.dueDate;
          if (due == null) continue;

          final hasTime = due.hour != 0 || due.minute != 0 || due.second != 0;
          final targetDate = hasTime
              ? due
              : DateTime(due.year, due.month, due.day, 9, 0);

          // 1. التنبيه الاستباقي قبل موعد انتهاء المهمة حسب إعداد المستخدم
          final leadMinutes = _resolvePreReminderLeadMinutes(
            task.estimatedMinutes,
          );
          if (leadMinutes > 0) {
            final preTarget = targetDate.subtract(
              Duration(minutes: leadMinutes),
            );
            if (preTarget.isAfter(now)) {
              final preId = _preNotificationIdForTask(task.id);
              nextIds.add(preId);
              await _scheduleSafe(
                id: preId,
                title: 'اقترب موعد: ${task.title}',
                body:
                    'تبقّى ${_formatLeadTime(leadMinutes)} على موعد انتهاء المهمة',
                scheduledDate: tz.TZDateTime.from(preTarget, tz.local),
                details: const NotificationDetails(android: _tasksChannel),
              );
            }
          }

          // 2. التنبيه عند حلول الموعد نفسه
          if (targetDate.isAfter(now)) {
            final dueId = _dueNotificationIdForTask(task.id);
            nextIds.add(dueId);

            final body = task.estimatedMinutes != null
                ? 'الوقت المحدد: ${task.estimatedMinutes} دقيقة'
                : 'حان موعد إنجاز هذه المهمة';

            await _scheduleSafe(
              id: dueId,
              title: 'موعد مهمة: ${task.title}',
              body: body,
              scheduledDate: tz.TZDateTime.from(targetDate, tz.local),
              details: const NotificationDetails(android: _tasksChannel),
            );
          }
        }
      }

      for (final oldId in previousIds.difference(nextIds)) {
        await _plugin.cancel(id: oldId);
      }

      await _prefs.setStringList(
        _scheduledIdsKey,
        nextIds.map((e) => e.toString()).toList(),
      );

      await _syncDailySummary(activeRootTasks.length);
    } catch (e, st) {
      debugPrint('NotificationService.syncTasks error: $e\n$st');
    }
  }

  Future<void> _syncDailySummary(int remainingCount) async {
    await _plugin.cancel(id: _dailySummaryId);
    if (!dailySummaryEnabled || remainingCount <= 0) return;

    final localNow = DateTime.now();
    var target = DateTime(
      localNow.year,
      localNow.month,
      localNow.day,
      dailyHour,
      dailyMinute,
    );
    if (!target.isAfter(localNow)) {
      target = target.add(const Duration(days: 1));
    }

    final body = remainingCount == 1
        ? 'تبقّت لديك مهمة واحدة لم تُنجز بعد.'
        : 'تبقّت لديك $remainingCount مهام لم تُنجز بعد.';

    await _scheduleSafe(
      id: _dailySummaryId,
      title: 'ملخص مهامك اليوم',
      body: body,
      scheduledDate: tz.TZDateTime.from(target, tz.local),
      details: const NotificationDetails(android: _summaryChannel),
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> _scheduleSafe({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime scheduledDate,
    required NotificationDetails details,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    try {
      await _plugin.zonedSchedule(
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledDate,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.alarmClock,
        matchDateTimeComponents: matchDateTimeComponents,
      );
    } catch (e) {
      debugPrint('alarmClock schedule failed ($e), trying exactAllowWhileIdle');
      try {
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          matchDateTimeComponents: matchDateTimeComponents,
        );
      } catch (e2) {
        debugPrint('exactAllowWhileIdle failed ($e2), fallback to inexact');
        await _plugin.zonedSchedule(
          id: id,
          title: title,
          body: body,
          scheduledDate: scheduledDate,
          notificationDetails: details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          matchDateTimeComponents: matchDateTimeComponents,
        );
      }
    }
  }

  Future<void> showTestNotification(int remainingCount) async {
    await requestPermissions();
    final body = remainingCount == 0
        ? 'الإشعارات تعمل بنجاح! لا توجد مهام متبقية لديك الآن.'
        : 'الإشعارات تعمل بنجاح! لديك حالياً $remainingCount مهام متبقية للإنجاز.';

    await _plugin.show(
      id: _testNotificationId,
      title: 'VaultTask',
      body: body,
      notificationDetails: const NotificationDetails(android: _tasksChannel),
    );
  }

  Future<void> scheduleTestIn15Seconds() async {
    await requestPermissions();
    final target = DateTime.now().add(const Duration(seconds: 15));
    await _scheduleSafe(
      id: _scheduledTestId,
      title: 'اختبار الجدولة الدقيقة',
      body: 'وصل التنبيه المجدول في موعده الدقيق بنجاح!',
      scheduledDate: tz.TZDateTime.from(target, tz.local),
      details: const NotificationDetails(android: _tasksChannel),
    );
  }

  int _resolvePreReminderLeadMinutes(int? estimatedMinutes) {
    final mode = preReminderMinutes;
    if (mode == preReminderOff) return 0;
    if (mode > 0) return mode;
    if (estimatedMinutes == null || estimatedMinutes <= 20) return 15;
    if (estimatedMinutes <= 45) return 20;
    if (estimatedMinutes <= 90) return 60;
    return 120;
  }

  String _formatLeadTime(int minutes) {
    return switch (minutes) {
      10 => '10 دقائق',
      15 => '15 دقيقة',
      20 => '20 دقيقة',
      30 => '30 دقيقة',
      60 => 'ساعة واحدة',
      120 => 'ساعتان',
      _ => '$minutes دقيقة',
    };
  }

  int _dueNotificationIdForTask(String taskId) {
    return 1000000 + ((taskId.hashCode & 0x1FFFFFFF) * 2);
  }

  int _preNotificationIdForTask(String taskId) {
    return _dueNotificationIdForTask(taskId) + 1;
  }
}
