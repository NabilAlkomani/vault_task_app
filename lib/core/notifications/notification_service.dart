import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

class NotificationService {
  static const _taskRemindersKey = 'notif_task_reminders_enabled';
  static const _dailySummaryKey = 'notif_daily_summary_enabled';
  static const _dailyHourKey = 'notif_daily_summary_hour';
  static const _dailyMinuteKey = 'notif_daily_summary_minute';
  static const _scheduledIdsKey = 'notif_scheduled_task_ids';

  static const _dailySummaryId = 999001;
  static const _testNotificationId = 999002;

  static const _tasksChannel = AndroidNotificationDetails(
    'vault_task_reminders',
    'مواعيد المهام',
    channelDescription: 'تنبيهات عند حلول موعد إنجاز المهام',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _summaryChannel = AndroidNotificationDetails(
    'vault_daily_summary',
    'الملخص اليومي',
    channelDescription: 'تذكير يومي بعدد المهام المتبقية',
    importance: Importance.defaultImportance,
    priority: Priority.defaultPriority,
  );

  final FlutterLocalNotificationsPlugin _plugin;
  final SharedPreferences _prefs;
  bool _initialized = false;

  NotificationService(this._prefs, [FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  bool get taskRemindersEnabled => _prefs.getBool(_taskRemindersKey) ?? true;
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
    final localOffsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
    for (final location in tz.timeZoneDatabase.locations.values) {
      // ignore: unrelated_type_equality_checks
      if (location.currentTimeZone.offset == localOffsetMs) {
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
    await android.requestExactAlarmsPermission();
    return granted ?? true;
  }

  Future<void> updateSettings({
    bool? taskReminders,
    bool? dailySummary,
    int? hour,
    int? minute,
    required List<TaskEntity> currentTasks,
  }) async {
    if (taskReminders != null) {
      await _prefs.setBool(_taskRemindersKey, taskReminders);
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

          // إذا لم يحدد المستخدم ساعة، ننبّهه الساعة 9 صباحاً في يوم الاستحقاق
          final hasTime = due.hour != 0 || due.minute != 0 || due.second != 0;
          final targetDate = hasTime
              ? due
              : DateTime(due.year, due.month, due.day, 9, 0);

          if (!targetDate.isAfter(now)) continue;

          final id = _notificationIdForTask(task.id);
          nextIds.add(id);

          final body = task.estimatedMinutes != null
              ? 'الوقت المحدد: ${task.estimatedMinutes} دقيقة'
              : 'حان موعد إنجاز هذه المهمة';

          await _scheduleSafe(
            id: id,
            title: 'موعد مهمة: ${task.title}',
            body: body,
            scheduledDate: tz.TZDateTime.from(targetDate, tz.local),
            details: const NotificationDetails(android: _tasksChannel),
          );
        }
      }

      // إلغاء تنبيهات المهام التي اكتملت أو حُذفت أو أُلغي موعدها
      for (final oldId in previousIds.difference(nextIds)) {
        await _plugin.cancel(id: oldId);
      }

      await _prefs.setStringList(
        _scheduledIdsKey,
        nextIds.map((e) => e.toString()).toList(),
      );

      // جدولة أو إلغاء التذكير اليومي بعدد المهام المتبقية
      await _syncDailySummary(activeRootTasks.length);
    } catch (_) {
      // لا نسمح لفشل إشعار بتعطيل تحميل المهام
    }
  }

  Future<void> _syncDailySummary(int remainingCount) async {
    await _plugin.cancel(id: _dailySummaryId);
    if (!dailySummaryEnabled || remainingCount <= 0) return;

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      dailyHour,
      dailyMinute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    final body = remainingCount == 1
        ? 'تبقّت لديك مهمة واحدة لم تُنجز بعد.'
        : 'تبقّت لديك $remainingCount مهام لم تُنجز بعد.';

    await _scheduleSafe(
      id: _dailySummaryId,
      title: 'ملخص مهامك اليوم',
      body: body,
      scheduledDate: scheduled,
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
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        matchDateTimeComponents: matchDateTimeComponents,
      );
    } catch (_) {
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

  int _notificationIdForTask(String taskId) {
    final hash = taskId.hashCode & 0x7FFFFFFF;
    if (hash == 0 || hash == _dailySummaryId || hash == _testNotificationId) {
      return 100001;
    }
    return hash;
  }
}
