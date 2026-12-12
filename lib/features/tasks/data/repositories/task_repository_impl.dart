import 'dart:async';

import 'package:drift/drift.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:vault_task_app/features/tasks/data/models/task_mapper.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TaskLocalDataSource _localDataSource;

  const TaskRepositoryImpl(this._localDataSource);

  @override
  Stream<Either<Failure, List<TaskEntity>>> watchTasks() {
    return _localDataSource.watchAllTasks().transform(
      StreamTransformer.fromHandlers(
        handleData: (records, sink) {
          sink.add(Right(records.map((r) => r.toEntity()).toList()));
        },
        handleError: (error, stackTrace, sink) {
          sink.add(Left(DatabaseFailure('فشل قراءة المهام: $error')));
        },
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> createTask(TaskEntity task) async {
    try {
      await _localDataSource.insertTask(task.toCompanion());
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل حفظ المهمة: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateTask(TaskEntity task) async {
    try {
      await _localDataSource.updateTask(task.toCompanion());
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل تعديل المهمة: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> toggleTaskCompletion({
    required String taskId,
    required bool isDone,
  }) async {
    try {
      final status = isDone ? TaskStatus.done.value : TaskStatus.todo.value;
      await _localDataSource.updateTaskStatus(taskId, status);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل تحديث حالة المهمة: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteTask(String taskId) async {
    try {
      await _localDataSource.deleteTaskById(taskId);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل حذف المهمة: $e'));
    }
  }

  @override
  Stream<Either<Failure, Map<String, List<String>>>> watchAllDependencies() {
    return _localDataSource.watchAllDependencies().transform(
      StreamTransformer.fromHandlers(
        handleData: (records, sink) {
          final map = <String, List<String>>{};
          for (final record in records) {
            map
                .putIfAbsent(record.taskId, () => [])
                .add(record.dependsOnTaskId);
          }
          sink.add(Right(map));
        },
        handleError: (error, stackTrace, sink) {
          sink.add(Left(DatabaseFailure('فشل قراءة الاعتماديات: $error')));
        },
      ),
    );
  }

  @override
  Future<Either<Failure, Unit>> addDependency({
    required String taskId,
    required String dependsOnTaskId,
  }) async {
    try {
      await _localDataSource.insertDependency(taskId, dependsOnTaskId);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل إضافة الاعتمادية: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> removeDependency({
    required String taskId,
    required String dependsOnTaskId,
  }) async {
    try {
      await _localDataSource.deleteDependency(taskId, dependsOnTaskId);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل إزالة الاعتمادية: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> logFocusSession({
    required String sessionId,
    required String taskId,
    required DateTime startedAt,
    required int durationSeconds,
    required bool wasCompleted,
  }) async {
    try {
      final addedMinutes = (durationSeconds / 60).ceil().clamp(1, 1440);
      await _localDataSource.insertFocusSessionAndAddMinutes(
        session: FocusSessionsCompanion(
          id: Value(sessionId),
          taskId: Value(taskId),
          startedAt: Value(startedAt),
          durationSeconds: Value(durationSeconds),
          wasCompleted: Value(wasCompleted),
        ),
        taskId: taskId,
        addedMinutes: addedMinutes,
      );
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل حفظ جلسة التركيز: $e'));
    }
  }
}
