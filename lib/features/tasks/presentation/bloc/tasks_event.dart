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

final class TaskAdded extends TasksEvent {
  final String title;
  final String? description;
  final String? projectId;
  final TaskPriority priority;
  final DateTime? dueDate;

  const TaskAdded({
    required this.title,
    this.description,
    this.projectId,
    this.priority = TaskPriority.medium,
    this.dueDate,
  });

  @override
  List<Object?> get props => [title, description, projectId, priority, dueDate];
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
