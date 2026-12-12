import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

extension TaskRecordMapper on TaskRecord {
  TaskEntity toEntity() {
    return TaskEntity(
      id: id,
      projectId: projectId,
      parentTaskId: parentTaskId,
      title: title,
      description: description,
      status: TaskStatus.fromString(status),
      priority: TaskPriority.fromLevel(priority),
      dueDate: dueDate,
      estimatedMinutes: estimatedMinutes,
      actualMinutes: actualMinutes,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension TaskEntityMapper on TaskEntity {
  TasksCompanion toCompanion() {
    return TasksCompanion(
      id: Value(id),
      projectId: Value(projectId),
      parentTaskId: Value(parentTaskId),
      title: Value(title),
      description: Value(description),
      status: Value(status.value),
      priority: Value(priority.level),
      dueDate: Value(dueDate),
      estimatedMinutes: Value(estimatedMinutes),
      actualMinutes: Value(actualMinutes),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }
}
