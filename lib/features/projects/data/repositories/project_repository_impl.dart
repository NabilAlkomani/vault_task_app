import 'dart:async';

import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/projects/data/datasources/project_local_datasource.dart';
import 'package:vault_task_app/features/projects/data/models/project_mapper.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/domain/repositories/project_repository.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  final ProjectLocalDataSource _localDataSource;

  const ProjectRepositoryImpl(this._localDataSource);

  @override
  Stream<Either<Failure, List<ProjectEntity>>> watchProjects() {
    return _localDataSource.watchAllProjects().transform(
      StreamTransformer.fromHandlers(
        handleData: (records, sink) {
          sink.add(Right(records.map((r) => r.toEntity()).toList()));
        },
        handleError: (error, stackTrace, sink) {
          sink.add(Left(DatabaseFailure('فشل قراءة المشاريع: $error')));
        },
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> createProject(ProjectEntity project) async {
    try {
      await _localDataSource.insertProject(project.toCompanion());
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل حفظ المشروع: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteProject(String projectId) async {
    try {
      await _localDataSource.deleteProjectById(projectId);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل حذف المشروع: $e'));
    }
  }
}
