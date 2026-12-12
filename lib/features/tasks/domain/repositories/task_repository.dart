import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

abstract interface class TaskRepository {
  Stream<Either<Failure, List<TaskEntity>>> watchTasks();
  Future<Either<Failure, Unit>> createTask(TaskEntity task);
  Future<Either<Failure, Unit>> updateTask(TaskEntity task);
  Future<Either<Failure, Unit>> toggleTaskCompletion({
    required String taskId,
    required bool isDone,
  });
  Future<Either<Failure, Unit>> deleteTask(String taskId);

  Stream<Either<Failure, Map<String, List<String>>>> watchAllDependencies();
  Future<Either<Failure, Unit>> addDependency({
    required String taskId,
    required String dependsOnTaskId,
  });
  Future<Either<Failure, Unit>> removeDependency({
    required String taskId,
    required String dependsOnTaskId,
  });

  Future<Either<Failure, Unit>> logFocusSession({
    required String sessionId,
    required String taskId,
    required DateTime startedAt,
    required int durationSeconds,
    required bool wasCompleted,
  });
}
