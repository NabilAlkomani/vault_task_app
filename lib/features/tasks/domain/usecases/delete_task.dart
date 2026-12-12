import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class DeleteTaskUseCase implements UseCase<Unit, String> {
  final TaskRepository _repository;

  const DeleteTaskUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(String taskId) {
    return _repository.deleteTask(taskId);
  }
}
