import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/notifications/notification_service.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

class NotificationsSettingsState extends Equatable {
  final bool taskRemindersEnabled;
  final bool dailySummaryEnabled;
  final int dailyHour;
  final int dailyMinute;

  const NotificationsSettingsState({
    required this.taskRemindersEnabled,
    required this.dailySummaryEnabled,
    required this.dailyHour,
    required this.dailyMinute,
  });

  NotificationsSettingsState copyWith({
    bool? taskRemindersEnabled,
    bool? dailySummaryEnabled,
    int? dailyHour,
    int? dailyMinute,
  }) {
    return NotificationsSettingsState(
      taskRemindersEnabled: taskRemindersEnabled ?? this.taskRemindersEnabled,
      dailySummaryEnabled: dailySummaryEnabled ?? this.dailySummaryEnabled,
      dailyHour: dailyHour ?? this.dailyHour,
      dailyMinute: dailyMinute ?? this.dailyMinute,
    );
  }

  @override
  List<Object> get props => [
    taskRemindersEnabled,
    dailySummaryEnabled,
    dailyHour,
    dailyMinute,
  ];
}

class NotificationsCubit extends Cubit<NotificationsSettingsState> {
  final NotificationService _service;

  NotificationsCubit(this._service)
    : super(
        NotificationsSettingsState(
          taskRemindersEnabled: _service.taskRemindersEnabled,
          dailySummaryEnabled: _service.dailySummaryEnabled,
          dailyHour: _service.dailyHour,
          dailyMinute: _service.dailyMinute,
        ),
      );

  Future<void> toggleTaskReminders(bool enabled, List<TaskEntity> tasks) async {
    if (enabled) await _service.requestPermissions();
    emit(state.copyWith(taskRemindersEnabled: enabled));
    await _service.updateSettings(taskReminders: enabled, currentTasks: tasks);
  }

  Future<void> toggleDailySummary(bool enabled, List<TaskEntity> tasks) async {
    if (enabled) await _service.requestPermissions();
    emit(state.copyWith(dailySummaryEnabled: enabled));
    await _service.updateSettings(dailySummary: enabled, currentTasks: tasks);
  }

  Future<void> updateDailyTime(
    int hour,
    int minute,
    List<TaskEntity> tasks,
  ) async {
    emit(state.copyWith(dailyHour: hour, dailyMinute: minute));
    await _service.updateSettings(
      hour: hour,
      minute: minute,
      currentTasks: tasks,
    );
  }

  Future<void> sendTestNotification(int remainingCount) {
    return _service.showTestNotification(remainingCount);
  }
}
