import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/create_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/delete_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/log_focus_session.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/manage_task_dependency.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/toggle_task_status.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/update_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/watch_tasks.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_state.dart';

import 'dart:async';

import 'package:vault_task_app/core/notifications/notification_service.dart';
import 'package:vault_task_app/core/stats/lifetime_stats_service.dart';

class TasksBloc extends Bloc<TasksEvent, TasksState> {
  final WatchTasksUseCase _watchTasks;
  final CreateTaskUseCase _createTask;
  final UpdateTaskUseCase _updateTask;
  final ToggleTaskStatusUseCase _toggleTaskStatus;
  final DeleteTaskUseCase _deleteTask;
  final WatchAllDependenciesUseCase _watchAllDependencies;
  final AddTaskDependencyUseCase _addDependency;
  final RemoveTaskDependencyUseCase _removeDependency;
  final LogFocusSessionUseCase _logFocusSession;
  final NotificationService _notificationService;
  final LifetimeStatsService _lifetimeStats;

  TasksBloc({
    required this._watchTasks,
    required this._createTask,
    required this._updateTask,
    required this._toggleTaskStatus,
    required this._deleteTask,
    required this._watchAllDependencies,
    required this._addDependency,
    required this._removeDependency,
    required this._logFocusSession,
    required this._notificationService,
    required this._lifetimeStats,
  }) : super(const TasksState()) {
    on<TasksSubscriptionRequested>(_onSubscriptionRequested);
    on<TasksDependenciesSubscriptionRequested>(
      _onDependenciesSubscriptionRequested,
    );
    on<TaskAdded>(_onTaskAdded);
    on<TaskUpdated>(_onTaskUpdated);
    on<TaskCompletionToggled>(_onTaskCompletionToggled);
    on<TaskDeleted>(_onTaskDeleted);
    on<TasksFilterChanged>(_onFilterChanged);
    on<TaskDependencyAdded>(_onDependencyAdded);
    on<TaskDependencyRemoved>(_onDependencyRemoved);
    on<TaskFocusSessionLogged>(_onFocusSessionLogged);
  }

  Future<void> _onSubscriptionRequested(
    TasksSubscriptionRequested event,
    Emitter<TasksState> emit,
  ) async {
    emit(state.copyWith(status: TasksStatus.loading));

    await emit.forEach<Either<Failure, List<TaskEntity>>>(
      _watchTasks(),
      onData: (result) => result.fold(
        (failure) => state.copyWith(
          status: TasksStatus.failure,
          errorMessage: failure.message,
        ),
        (tasks) {
          final rootCompleted = tasks
              .where((t) => t.parentTaskId == null && t.isCompleted)
              .length;
          final totalFocus = tasks.fold<int>(
            0,
            (sum, t) => sum + t.actualMinutes,
          );
          unawaited(
            _lifetimeStats.initializeIfNeeded(
              currentCompletedTasks: rootCompleted,
              currentFocusMinutes: totalFocus,
            ),
          );
          unawaited(_notificationService.syncTasks(tasks));
          return state.copyWith(
            status: TasksStatus.loaded,
            tasks: tasks,
            clearError: true,
          );
        },
      ),
    );
  }

  Future<void> _onDependenciesSubscriptionRequested(
    TasksDependenciesSubscriptionRequested event,
    Emitter<TasksState> emit,
  ) async {
    await emit.forEach<Either<Failure, Map<String, List<String>>>>(
      _watchAllDependencies(),
      onData: (result) => result.fold(
        (failure) => state.copyWith(errorMessage: failure.message),
        (deps) => state.copyWith(dependenciesByTaskId: deps),
      ),
    );
  }

  Future<void> _onTaskAdded(TaskAdded event, Emitter<TasksState> emit) async {
    final result = await _createTask(
      CreateTaskParams(
        title: event.title,
        description: event.description,
        projectId: event.projectId,
        parentTaskId: event.parentTaskId,
        priority: event.priority,
        dueDate: event.dueDate,
        estimatedMinutes: event.estimatedMinutes,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onTaskUpdated(
    TaskUpdated event,
    Emitter<TasksState> emit,
  ) async {
    final result = await _updateTask(event.task);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onTaskCompletionToggled(
    TaskCompletionToggled event,
    Emitter<TasksState> emit,
  ) async {
    if (event.isDone && state.isTaskBlocked(event.taskId)) {
      emit(
        state.copyWith(
          errorMessage:
              'لا يمكن إكمال هذه المهمة قبل إنهاء المهام التي تعتمد عليها',
        ),
      );
      emit(state.copyWith(clearError: true));
      return;
    }

    final existingTask = state.taskById(event.taskId);
    final result = await _toggleTaskStatus(
      ToggleTaskStatusParams(taskId: event.taskId, isDone: event.isDone),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {
        if (existingTask != null &&
            !existingTask.isSubtask &&
            existingTask.isCompleted != event.isDone) {
          if (event.isDone) {
            unawaited(_lifetimeStats.incrementCompletedTasks());
          } else {
            unawaited(_lifetimeStats.decrementCompletedTasks());
          }
        }
        emit(state.copyWith(clearError: true));
      },
    );
  }

  Future<void> _onTaskDeleted(
    TaskDeleted event,
    Emitter<TasksState> emit,
  ) async {
    final result = await _deleteTask(event.taskId);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  void _onFilterChanged(TasksFilterChanged event, Emitter<TasksState> emit) {
    emit(state.copyWith(filter: event.filter));
  }

  Future<void> _onDependencyAdded(
    TaskDependencyAdded event,
    Emitter<TasksState> emit,
  ) async {
    final result = await _addDependency(
      AddTaskDependencyParams(
        taskId: event.taskId,
        dependsOnTaskId: event.dependsOnTaskId,
        existingDependencies: state.dependenciesByTaskId,
      ),
    );

    result.fold((failure) {
      emit(state.copyWith(errorMessage: failure.message));
      emit(state.copyWith(clearError: true));
    }, (_) => emit(state.copyWith(clearError: true)));
  }

  Future<void> _onDependencyRemoved(
    TaskDependencyRemoved event,
    Emitter<TasksState> emit,
  ) async {
    final result = await _removeDependency(
      RemoveTaskDependencyParams(
        taskId: event.taskId,
        dependsOnTaskId: event.dependsOnTaskId,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onFocusSessionLogged(
    TaskFocusSessionLogged event,
    Emitter<TasksState> emit,
  ) async {
    final result = await _logFocusSession(
      LogFocusSessionParams(
        taskId: event.taskId,
        startedAt: event.startedAt,
        durationSeconds: event.durationSeconds,
        wasCompleted: event.wasCompleted,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) {
        final addedMinutes = (event.durationSeconds / 60).ceil().clamp(1, 1440);
        unawaited(_lifetimeStats.addFocusMinutes(addedMinutes));
        emit(state.copyWith(clearError: true));
      },
    );
  }
}
