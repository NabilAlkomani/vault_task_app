import 'package:drift/drift.dart';

@DataClassName('ProjectRecord')
class Projects extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().withLength(min: 1, max: 120)();
  TextColumn get colorHex => text().withDefault(const Constant('#6366F1'))();
  IntColumn get iconCode => integer().withDefault(const Constant(0xe2c7))();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TaskRecord')
class Tasks extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text().nullable().references(
    Projects,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get parentTaskId => text().nullable()();
  TextColumn get title => text().withLength(min: 1, max: 255)();
  TextColumn get description => text().nullable()();
  TextColumn get status => text().withDefault(const Constant('todo'))();
  IntColumn get priority => integer().withDefault(const Constant(2))();
  DateTimeColumn get dueDate => dateTime().nullable()();
  DateTimeColumn get reminderAt => dateTime().nullable()();
  TextColumn get recurrenceRule => text().nullable()();
  IntColumn get estimatedMinutes => integer().nullable()();
  IntColumn get actualMinutes => integer().withDefault(const Constant(0))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (parent_task_id) REFERENCES tasks(id) ON DELETE CASCADE',
  ];
}

@DataClassName('TaskDependencyRecord')
class TaskDependencies extends Table {
  TextColumn get taskId => text()();
  TextColumn get dependsOnTaskId => text()();

  @override
  Set<Column<Object>> get primaryKey => {taskId, dependsOnTaskId};

  @override
  List<String> get customConstraints => [
    'FOREIGN KEY (task_id) REFERENCES tasks(id) ON DELETE CASCADE',
    'FOREIGN KEY (depends_on_task_id) REFERENCES tasks(id) ON DELETE CASCADE',
    'CHECK (task_id != depends_on_task_id)',
  ];
}

@DataClassName('NoteRecord')
class Notes extends Table {
  TextColumn get id => text()();
  TextColumn get projectId => text().nullable().references(
    Projects,
    #id,
    onDelete: KeyAction.setNull,
  )();
  TextColumn get title => text().withLength(min: 1, max: 255)();
  TextColumn get contentJson => text().withDefault(const Constant('[]'))();
  TextColumn get plainText => text().withDefault(const Constant(''))();
  BoolColumn get isPinned => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AttachmentRecord')
class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().nullable().references(Tasks, #id, onDelete: KeyAction.cascade)();
  TextColumn get noteId =>
      text().nullable().references(Notes, #id, onDelete: KeyAction.cascade)();
  TextColumn get originalName => text()();
  TextColumn get mimeType => text()();
  IntColumn get sizeBytes => integer()();
  TextColumn get localEncryptedPath => text()();
  TextColumn get thumbnailEncryptedPath => text().nullable()();
  TextColumn get encryptionIv => text()();
  TextColumn get sha256Hash => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('TagRecord')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text().unique()();
  TextColumn get colorHex => text().withDefault(const Constant('#14B8A6'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EntityTagRecord')
class EntityTags extends Table {
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();
  TextColumn get entityId => text()();
  TextColumn get entityType => text()();

  @override
  Set<Column<Object>> get primaryKey => {tagId, entityId, entityType};
}

@DataClassName('FocusSessionRecord')
class FocusSessions extends Table {
  TextColumn get id => text()();
  TextColumn get taskId =>
      text().nullable().references(Tasks, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get startedAt => dateTime()();
  IntColumn get durationSeconds => integer()();
  BoolColumn get wasCompleted => boolean().withDefault(const Constant(true))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}
