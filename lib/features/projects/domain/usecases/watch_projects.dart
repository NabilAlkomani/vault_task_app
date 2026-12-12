import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/domain/repositories/project_repository.dart';

class WatchProjectsUseCase {
  final ProjectRepository _repository;

  const WatchProjectsUseCase(this._repository);

  Stream<Either<Failure, List<ProjectEntity>>> call() {
    return _repository.watchProjects();
  }
}
