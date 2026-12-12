import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/create_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/delete_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/toggle_task_status.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/watch_tasks.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_state.dart';

class TasksBloc extends Bloc<TasksEvent, TasksState> {
  final WatchTasksUseCase _watchTasks;
  final CreateTaskUseCase _createTask;
  final ToggleTaskStatusUseCase _toggleTaskStatus;
  final DeleteTaskUseCase _deleteTask;

  TasksBloc({
    required WatchTasksUseCase watchTasks,
    required CreateTaskUseCase createTask,
    required ToggleTaskStatusUseCase toggleTaskStatus,
    required DeleteTaskUseCase deleteTask,
  }) : _watchTasks = watchTasks,
       _createTask = createTask,
       _toggleTaskStatus = toggleTaskStatus,
       _deleteTask = deleteTask,
       super(const TasksState()) {
    on<TasksSubscriptionRequested>(_onSubscriptionRequested);
    on<TaskAdded>(_onTaskAdded);
    on<TaskCompletionToggled>(_onTaskCompletionToggled);
    on<TaskDeleted>(_onTaskDeleted);
    on<TasksFilterChanged>(_onFilterChanged);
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
        (tasks) => state.copyWith(
          status: TasksStatus.loaded,
          tasks: tasks,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onTaskAdded(TaskAdded event, Emitter<TasksState> emit) async {
    final result = await _createTask(
      CreateTaskParams(
        title: event.title,
        description: event.description,
        priority: event.priority,
        dueDate: event.dueDate,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onTaskCompletionToggled(
    TaskCompletionToggled event,
    Emitter<TasksState> emit,
  ) async {
    final result = await _toggleTaskStatus(
      ToggleTaskStatusParams(taskId: event.taskId, isDone: event.isDone),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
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
}
