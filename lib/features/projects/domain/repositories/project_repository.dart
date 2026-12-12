import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';

abstract interface class ProjectRepository {
  Stream<Either<Failure, List<ProjectEntity>>> watchProjects();
  Future<Either<Failure, Unit>> createProject(ProjectEntity project);
  Future<Either<Failure, Unit>> deleteProject(String projectId);
}
