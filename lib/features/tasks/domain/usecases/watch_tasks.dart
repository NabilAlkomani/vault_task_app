import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class WatchTasksUseCase {
  final TaskRepository _repository;

  const WatchTasksUseCase(this._repository);

  Stream<Either<Failure, List<TaskEntity>>> call() {
    return _repository.watchTasks();
  }
}
