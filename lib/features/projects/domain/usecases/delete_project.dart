import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/projects/domain/repositories/project_repository.dart';

class DeleteProjectUseCase implements UseCase<Unit, String> {
  final ProjectRepository _repository;

  const DeleteProjectUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(String projectId) {
    return _repository.deleteProject(projectId);
  }
}
