import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

abstract interface class TaskRepository {
  Stream<Either<Failure, List<TaskEntity>>> watchTasks();
  Future<Either<Failure, Unit>> createTask(TaskEntity task);
  Future<Either<Failure, Unit>> toggleTaskCompletion({
    required String taskId,
    required bool isDone,
  });
  Future<Either<Failure, Unit>> deleteTask(String taskId);
}
