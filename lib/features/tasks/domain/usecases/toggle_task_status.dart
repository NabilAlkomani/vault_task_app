import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class ToggleTaskStatusParams extends Equatable {
  final String taskId;
  final bool isDone;

  const ToggleTaskStatusParams({required this.taskId, required this.isDone});

  @override
  List<Object> get props => [taskId, isDone];
}

class ToggleTaskStatusUseCase implements UseCase<Unit, ToggleTaskStatusParams> {
  final TaskRepository _repository;

  const ToggleTaskStatusUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(ToggleTaskStatusParams params) {
    return _repository.toggleTaskCompletion(
      taskId: params.taskId,
      isDone: params.isDone,
    );
  }
}
