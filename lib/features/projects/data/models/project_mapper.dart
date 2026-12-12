import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';

extension ProjectRecordMapper on ProjectRecord {
  ProjectEntity toEntity() {
    return ProjectEntity(
      id: id,
      name: name,
      colorHex: colorHex,
      iconCode: iconCode,
      isArchived: isArchived,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension ProjectEntityMapper on ProjectEntity {
  ProjectsCompanion toCompanion() {
    return ProjectsCompanion(
      id: Value(id),
      name: Value(name),
      colorHex: Value(colorHex),
      iconCode: Value(iconCode),
      isArchived: Value(isArchived),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }
}
