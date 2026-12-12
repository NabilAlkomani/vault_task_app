import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';

abstract interface class ProjectLocalDataSource {
  Stream<List<ProjectRecord>> watchAllProjects();
  Future<void> insertProject(ProjectsCompanion project);
  Future<void> deleteProjectById(String projectId);
}

class ProjectLocalDataSourceImpl implements ProjectLocalDataSource {
  final AppDatabase _db;

  const ProjectLocalDataSourceImpl(this._db);

  @override
  Stream<List<ProjectRecord>> watchAllProjects() {
    return (_db.select(_db.projects)
          ..where((p) => p.isArchived.equals(false))
          ..orderBy([
            (p) =>
                OrderingTerm(expression: p.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  @override
  Future<void> insertProject(ProjectsCompanion project) async {
    await _db.into(_db.projects).insert(project);
  }

  @override
  Future<void> deleteProjectById(String projectId) async {
    await (_db.delete(_db.projects)..where((p) => p.id.equals(projectId))).go();
  }
}
