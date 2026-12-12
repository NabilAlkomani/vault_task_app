import 'package:equatable/equatable.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';

enum TasksStatus { initial, loading, loaded, failure }

class TasksState extends Equatable {
  final TasksStatus status;
  final List<TaskEntity> tasks;
  final Map<String, List<String>> dependenciesByTaskId;
  final TaskFilter filter;
  final String? errorMessage;

  const TasksState({
    this.status = TasksStatus.initial,
    this.tasks = const [],
    this.dependenciesByTaskId = const {},
    this.filter = TaskFilter.all,
    this.errorMessage,
  });

  /// جميع المهام الرئيسية (المستقلة ومهام المشاريع) — تُستخدم للمشاريع والإحصائيات
  List<TaskEntity> get rootTasks =>
      tasks.where((t) => t.parentTaskId == null).toList();

  /// المهام المستقلة فقط (بدون مشروع) — تُعرض في تبويب المهام الرئيسي
  List<TaskEntity> get standaloneTasks =>
      rootTasks.where((t) => t.projectId == null).toList();

  List<TaskEntity> get filteredTasks {
    return switch (filter) {
      TaskFilter.all => standaloneTasks,
      TaskFilter.active =>
        standaloneTasks.where((t) => !t.isCompleted).toList(),
      TaskFilter.completed =>
        standaloneTasks.where((t) => t.isCompleted).toList(),
    };
  }

  int get completedCount => standaloneTasks.where((t) => t.isCompleted).length;
  int get totalCount => standaloneTasks.length;

  TaskEntity? taskById(String id) {
    for (final task in tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  List<TaskEntity> subtasksOf(String parentId) {
    return tasks.where((t) => t.parentTaskId == parentId).toList();
  }

  List<TaskEntity> dependenciesOf(String taskId) {
    final ids = dependenciesByTaskId[taskId] ?? const [];
    final result = <TaskEntity>[];
    for (final depId in ids) {
      final depTask = taskById(depId);
      if (depTask != null) result.add(depTask);
    }
    return result;
  }

  bool isTaskBlocked(String taskId) {
    return dependenciesOf(taskId).any((dep) => !dep.isCompleted);
  }

  TasksState copyWith({
    TasksStatus? status,
    List<TaskEntity>? tasks,
    Map<String, List<String>>? dependenciesByTaskId,
    TaskFilter? filter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return TasksState(
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      dependenciesByTaskId: dependenciesByTaskId ?? this.dependenciesByTaskId,
      filter: filter ?? this.filter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    tasks,
    dependenciesByTaskId,
    filter,
    errorMessage,
  ];
}
