import 'package:equatable/equatable.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

enum TaskFilter { all, active, completed }

sealed class TasksEvent extends Equatable {
  const TasksEvent();

  @override
  List<Object?> get props => [];
}

final class TasksSubscriptionRequested extends TasksEvent {
  const TasksSubscriptionRequested();
}

final class TasksDependenciesSubscriptionRequested extends TasksEvent {
  const TasksDependenciesSubscriptionRequested();
}

final class TaskAdded extends TasksEvent {
  final String title;
  final String? description;
  final String? projectId;
  final String? parentTaskId;
  final TaskPriority priority;
  final DateTime? dueDate;
  final int? estimatedMinutes;

  const TaskAdded({
    required this.title,
    this.description,
    this.projectId,
    this.parentTaskId,
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.estimatedMinutes,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    projectId,
    parentTaskId,
    priority,
    dueDate,
    estimatedMinutes,
  ];
}

final class TaskUpdated extends TasksEvent {
  final TaskEntity task;

  const TaskUpdated(this.task);

  @override
  List<Object> get props => [task];
}

final class TaskCompletionToggled extends TasksEvent {
  final String taskId;
  final bool isDone;

  const TaskCompletionToggled({required this.taskId, required this.isDone});

  @override
  List<Object> get props => [taskId, isDone];
}

final class TaskDeleted extends TasksEvent {
  final String taskId;

  const TaskDeleted(this.taskId);

  @override
  List<Object> get props => [taskId];
}

final class TasksFilterChanged extends TasksEvent {
  final TaskFilter filter;

  const TasksFilterChanged(this.filter);

  @override
  List<Object> get props => [filter];
}

final class TaskDependencyAdded extends TasksEvent {
  final String taskId;
  final String dependsOnTaskId;

  const TaskDependencyAdded({
    required this.taskId,
    required this.dependsOnTaskId,
  });

  @override
  List<Object> get props => [taskId, dependsOnTaskId];
}

final class TaskDependencyRemoved extends TasksEvent {
  final String taskId;
  final String dependsOnTaskId;

  const TaskDependencyRemoved({
    required this.taskId,
    required this.dependsOnTaskId,
  });

  @override
  List<Object> get props => [taskId, dependsOnTaskId];
}

final class TaskFocusSessionLogged extends TasksEvent {
  final String taskId;
  final DateTime startedAt;
  final int durationSeconds;
  final bool wasCompleted;

  const TaskFocusSessionLogged({
    required this.taskId,
    required this.startedAt,
    required this.durationSeconds,
    this.wasCompleted = true,
  });

  @override
  List<Object> get props => [taskId, startedAt, durationSeconds, wasCompleted];
}
