import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';

abstract interface class TaskLocalDataSource {
  Stream<List<TaskRecord>> watchAllTasks();
  Future<void> insertTask(TasksCompanion task);
  Future<void> updateTask(TasksCompanion task);
  Future<void> updateTaskStatus(String taskId, String status);
  Future<void> deleteTaskById(String taskId);

  Stream<List<TaskDependencyRecord>> watchAllDependencies();
  Future<void> insertDependency(String taskId, String dependsOnTaskId);
  Future<void> deleteDependency(String taskId, String dependsOnTaskId);

  Future<void> insertFocusSessionAndAddMinutes({
    required FocusSessionsCompanion session,
    required String taskId,
    required int addedMinutes,
  });
}

class TaskLocalDataSourceImpl implements TaskLocalDataSource {
  final AppDatabase _db;

  const TaskLocalDataSourceImpl(this._db);

  @override
  Stream<List<TaskRecord>> watchAllTasks() {
    return (_db.select(_db.tasks)..orderBy([
          (t) => OrderingTerm(expression: t.priority, mode: OrderingMode.desc),
          (t) => OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
        ]))
        .watch();
  }

  @override
  Future<void> insertTask(TasksCompanion task) async {
    await _db.into(_db.tasks).insert(task);
  }

  @override
  Future<void> updateTask(TasksCompanion task) async {
    await (_db.update(
      _db.tasks,
    )..where((t) => t.id.equals(task.id.value))).write(task);
  }

  @override
  Future<void> updateTaskStatus(String taskId, String status) async {
    await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(status: Value(status), updatedAt: Value(DateTime.now())),
    );
  }

  @override
  Future<void> deleteTaskById(String taskId) async {
    await (_db.delete(_db.tasks)..where((t) => t.id.equals(taskId))).go();
  }

  @override
  Stream<List<TaskDependencyRecord>> watchAllDependencies() {
    return _db.select(_db.taskDependencies).watch();
  }

  @override
  Future<void> insertDependency(String taskId, String dependsOnTaskId) async {
    await _db
        .into(_db.taskDependencies)
        .insert(
          TaskDependenciesCompanion.insert(
            taskId: taskId,
            dependsOnTaskId: dependsOnTaskId,
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<void> deleteDependency(String taskId, String dependsOnTaskId) async {
    await (_db.delete(_db.taskDependencies)..where(
          (d) =>
              d.taskId.equals(taskId) &
              d.dependsOnTaskId.equals(dependsOnTaskId),
        ))
        .go();
  }

  @override
  Future<void> insertFocusSessionAndAddMinutes({
    required FocusSessionsCompanion session,
    required String taskId,
    required int addedMinutes,
  }) async {
    await _db.transaction(() async {
      await _db.into(_db.focusSessions).insert(session);
      final existing = await (_db.select(
        _db.tasks,
      )..where((t) => t.id.equals(taskId))).getSingleOrNull();
      if (existing != null) {
        await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
          TasksCompanion(
            actualMinutes: Value(existing.actualMinutes + addedMinutes),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
    });
  }
}
