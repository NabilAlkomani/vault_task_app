import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';

abstract interface class TaskLocalDataSource {
  Stream<List<TaskRecord>> watchAllTasks();
  Future<void> insertTask(TasksCompanion task);
  Future<void> updateTaskStatus(String taskId, String status);
  Future<void> deleteTaskById(String taskId);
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
  Future<void> updateTaskStatus(String taskId, String status) async {
    await (_db.update(_db.tasks)..where((t) => t.id.equals(taskId))).write(
      TasksCompanion(status: Value(status), updatedAt: Value(DateTime.now())),
    );
  }

  @override
  Future<void> deleteTaskById(String taskId) async {
    await (_db.delete(_db.tasks)..where((t) => t.id.equals(taskId))).go();
  }
}
