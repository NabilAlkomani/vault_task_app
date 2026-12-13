import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/core/security/backup_crypto_service.dart';
import 'package:vault_task_app/core/security/file_encryption_service.dart';
import 'package:vault_task_app/core/stats/lifetime_stats_service.dart';

typedef _JsonMap = Map<String, dynamic>;

class BackupSummary {
  final int projectsCount;
  final int tasksCount;
  final int notesCount;
  final int attachmentsCount;

  const BackupSummary({
    required this.projectsCount,
    required this.tasksCount,
    required this.notesCount,
    required this.attachmentsCount,
  });
}

class LocalBackupService {
  static const _lastLocalBackupKey = 'backup_last_local_iso';
  static const _lastDriveBackupKey = 'backup_last_drive_iso';

  final AppDatabase _db;
  final FileEncryptionService _fileEncryption;
  final BackupCryptoService _crypto;
  final LifetimeStatsService _lifetimeStats;
  final SharedPreferences _prefs;

  const LocalBackupService({
    required this._db,
    required this._fileEncryption,
    required this._crypto,
    required this._lifetimeStats,
    required this._prefs,
  });

  DateTime? get lastLocalBackupAt => _readDate(_lastLocalBackupKey);
  DateTime? get lastDriveBackupAt => _readDate(_lastDriveBackupKey);

  DateTime? _readDate(String key) {
    final raw = _prefs.getString(key);
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> markLocalBackupNow() async {
    await _prefs.setString(
      _lastLocalBackupKey,
      DateTime.now().toIso8601String(),
    );
  }

  Future<void> markDriveBackupNow() async {
    await _prefs.setString(
      _lastDriveBackupKey,
      DateTime.now().toIso8601String(),
    );
  }

  Future<Uint8List> buildBackupBytes({required String password}) async {
    final projects = await _db.select(_db.projects).get();
    final tasks = await _db.select(_db.tasks).get();
    final dependencies = await _db.select(_db.taskDependencies).get();
    final notes = await _db.select(_db.notes).get();
    final attachments = await _db.select(_db.attachments).get();
    final tags = await _db.select(_db.tags).get();
    final entityTags = await _db.select(_db.entityTags).get();
    final focusSessions = await _db.select(_db.focusSessions).get();

    final encodedAttachments = <_JsonMap>[];
    for (final att in attachments) {
      String? base64Data;
      try {
        final plainBytes = await _fileEncryption.decryptFileToMemory(
          att.localEncryptedPath,
        );
        base64Data = base64Encode(plainBytes);
      } catch (_) {
        // إذا كان الملف مفقوداً من القرص نتجاوز بياناته الثنائية دون تعطيل النسخة
      }

      encodedAttachments.add({
        'id': att.id,
        'taskId': att.taskId,
        'noteId': att.noteId,
        'originalName': att.originalName,
        'mimeType': att.mimeType,
        'sizeBytes': att.sizeBytes,
        'createdAt': att.createdAt.toIso8601String(),
        'dataBase64': base64Data,
      });
    }

    final snapshot = _JsonMap.from({
      'formatVersion': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'lifetimeStats': {
        'completedTasks': _lifetimeStats.completedTasks,
        'focusMinutes': _lifetimeStats.focusMinutes,
      },
      'projects': projects
          .map(
            (e) => {
              'id': e.id,
              'name': e.name,
              'colorHex': e.colorHex,
              'iconCode': e.iconCode,
              'isArchived': e.isArchived,
              'createdAt': e.createdAt.toIso8601String(),
              'updatedAt': e.updatedAt.toIso8601String(),
            },
          )
          .toList(),
      'tasks': tasks
          .map(
            (e) => {
              'id': e.id,
              'projectId': e.projectId,
              'parentTaskId': e.parentTaskId,
              'title': e.title,
              'description': e.description,
              'status': e.status,
              'priority': e.priority,
              'dueDate': e.dueDate?.toIso8601String(),
              'reminderAt': e.reminderAt?.toIso8601String(),
              'recurrenceRule': e.recurrenceRule,
              'estimatedMinutes': e.estimatedMinutes,
              'actualMinutes': e.actualMinutes,
              'sortOrder': e.sortOrder,
              'createdAt': e.createdAt.toIso8601String(),
              'updatedAt': e.updatedAt.toIso8601String(),
            },
          )
          .toList(),
      'taskDependencies': dependencies
          .map(
            (e) => {
              'taskId': e.taskId,
              'dependsOnTaskId': e.dependsOnTaskId,
            },
          )
          .toList(),
      'notes': notes
          .map(
            (e) => {
              'id': e.id,
              'projectId': e.projectId,
              'title': e.title,
              'contentJson': e.contentJson,
              'plainText': e.plainText,
              'isPinned': e.isPinned,
              'createdAt': e.createdAt.toIso8601String(),
              'updatedAt': e.updatedAt.toIso8601String(),
            },
          )
          .toList(),
      'attachments': encodedAttachments,
      'tags': tags
          .map(
            (e) => {
              'id': e.id,
              'name': e.name,
              'colorHex': e.colorHex,
              'createdAt': e.createdAt.toIso8601String(),
            },
          )
          .toList(),
      'entityTags': entityTags
          .map(
            (e) => {
              'tagId': e.tagId,
              'entityId': e.entityId,
              'entityType': e.entityType,
            },
          )
          .toList(),
      'focusSessions': focusSessions
          .map(
            (e) => {
              'id': e.id,
              'taskId': e.taskId,
              'startedAt': e.startedAt.toIso8601String(),
              'durationSeconds': e.durationSeconds,
              'wasCompleted': e.wasCompleted,
            },
          )
          .toList(),
    });

    return _crypto.packAndProtect(
      jsonPayload: jsonEncode(snapshot),
      password: password,
    );
  }

  Future<File> exportToShareableFile({required String password}) async {
    final bytes = await buildBackupBytes(password: password);
    final tempDir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp = '${now.year}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}';

    final file = File(p.join(tempDir.path, 'VaultTask_$stamp.vault'));
    await file.writeAsBytes(bytes, flush: true);
    await markLocalBackupNow();
    return file;
  }

  Future<BackupSummary> restoreFromBytes({
    required Uint8List archiveBytes,
    required String password,
  }) async {
    final jsonString = await _crypto.unpackAndVerify(
      archiveBytes: archiveBytes,
      password: password,
    );

    final decoded = jsonDecode(jsonString);
    if (decoded is! _JsonMap) {
      throw const BackupCryptoException(
        'بنية بيانات النسخة الاحتياطية غير صالحة',
      );
    }

    final projectsJson = _listOfMaps(decoded['projects']);
    final tasksJson = _listOfMaps(decoded['tasks']);
    final depsJson = _listOfMaps(decoded['taskDependencies']);
    final notesJson = _listOfMaps(decoded['notes']);
    final attachmentsJson = _listOfMaps(decoded['attachments']);
    final tagsJson = _listOfMaps(decoded['tags']);
    final entityTagsJson = _listOfMaps(decoded['entityTags']);
    final focusJson = _listOfMaps(decoded['focusSessions']);

    final restoredAttachments = <AttachmentsCompanion>[];
    final activeAttachmentPaths = <String>{};

    for (final att in attachmentsJson) {
      final base64Data = att['dataBase64'] as String?;
      if (base64Data == null || base64Data.isEmpty) continue;

      final plainBytes = base64Decode(base64Data);
      final id = att['id'] as String;
      final encrypted = await _fileEncryption.encryptBytes(
        plainBytes: plainBytes,
        attachmentId: id,
      );
      activeAttachmentPaths.add(encrypted.encryptedPath);

      restoredAttachments.add(
        AttachmentsCompanion(
          id: Value(id),
          taskId: Value(att['taskId'] as String?),
          noteId: Value(att['noteId'] as String?),
          originalName: Value(att['originalName'] as String),
          mimeType: Value(att['mimeType'] as String),
          sizeBytes: Value(encrypted.sizeBytes),
          localEncryptedPath: Value(encrypted.encryptedPath),
          encryptionIv: Value(encrypted.encryptionIvHex),
          sha256Hash: Value(encrypted.sha256Hash),
          createdAt: Value(DateTime.parse(att['createdAt'] as String)),
        ),
      );
    }

    await _db.transaction(() async {
      await _db.delete(_db.entityTags).go();
      await _db.delete(_db.taskDependencies).go();
      await _db.delete(_db.focusSessions).go();
      await _db.delete(_db.attachments).go();
      await _db.delete(_db.notes).go();
      await _db.delete(_db.tasks).go();
      await _db.delete(_db.tags).go();
      await _db.delete(_db.projects).go();

      for (final item in projectsJson) {
        await _db.into(_db.projects).insert(
              ProjectsCompanion(
                id: Value(item['id'] as String),
                name: Value(item['name'] as String),
                colorHex: Value(item['colorHex'] as String),
                iconCode: Value(item['iconCode'] as int),
                isArchived: Value(item['isArchived'] as bool),
                createdAt: Value(DateTime.parse(item['createdAt'] as String)),
                updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
              ),
            );
      }

      for (final item in tagsJson) {
        await _db.into(_db.tags).insert(
              TagsCompanion(
                id: Value(item['id'] as String),
                name: Value(item['name'] as String),
                colorHex: Value(item['colorHex'] as String),
                createdAt: Value(DateTime.parse(item['createdAt'] as String)),
              ),
            );
      }

      final rootTasks =
          tasksJson.where((t) => t['parentTaskId'] == null).toList();
      final subTasks =
          tasksJson.where((t) => t['parentTaskId'] != null).toList();

      for (final item in [...rootTasks, ...subTasks]) {
        await _db.into(_db.tasks).insert(
              TasksCompanion(
                id: Value(item['id'] as String),
                projectId: Value(item['projectId'] as String?),
                parentTaskId: Value(item['parentTaskId'] as String?),
                title: Value(item['title'] as String),
                description: Value(item['description'] as String?),
                status: Value(item['status'] as String),
                priority: Value(item['priority'] as int),
                dueDate: Value(_parseNullableDate(item['dueDate'])),
                reminderAt: Value(_parseNullableDate(item['reminderAt'])),
                recurrenceRule: Value(item['recurrenceRule'] as String?),
                estimatedMinutes: Value(item['estimatedMinutes'] as int?),
                actualMinutes: Value(item['actualMinutes'] as int),
                sortOrder: Value(item['sortOrder'] as int),
                createdAt: Value(DateTime.parse(item['createdAt'] as String)),
                updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
              ),
            );
      }

      for (final item in depsJson) {
        await _db.into(_db.taskDependencies).insert(
              TaskDependenciesCompanion(
                taskId: Value(item['taskId'] as String),
                dependsOnTaskId: Value(item['dependsOnTaskId'] as String),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final item in notesJson) {
        await _db.into(_db.notes).insert(
              NotesCompanion(
                id: Value(item['id'] as String),
                projectId: Value(item['projectId'] as String?),
                title: Value(item['title'] as String),
                contentJson: Value(item['contentJson'] as String),
                plainText: Value(item['plainText'] as String),
                isPinned: Value(item['isPinned'] as bool),
                createdAt: Value(DateTime.parse(item['createdAt'] as String)),
                updatedAt: Value(DateTime.parse(item['updatedAt'] as String)),
              ),
            );
      }

      for (final attCompanion in restoredAttachments) {
        await _db.into(_db.attachments).insert(attCompanion);
      }

      for (final item in entityTagsJson) {
        await _db.into(_db.entityTags).insert(
              EntityTagsCompanion(
                tagId: Value(item['tagId'] as String),
                entityId: Value(item['entityId'] as String),
                entityType: Value(item['entityType'] as String),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }

      for (final item in focusJson) {
        await _db.into(_db.focusSessions).insert(
              FocusSessionsCompanion(
                id: Value(item['id'] as String),
                taskId: Value(item['taskId'] as String?),
                startedAt: Value(DateTime.parse(item['startedAt'] as String)),
                durationSeconds: Value(item['durationSeconds'] as int),
                wasCompleted: Value(item['wasCompleted'] as bool),
              ),
            );
      }
    });

    final statsMap = decoded['lifetimeStats'];
    if (statsMap is _JsonMap) {
      await _lifetimeStats.restoreStats(
        completedTasks: (statsMap['completedTasks'] as int?) ?? 0,
        focusMinutes: (statsMap['focusMinutes'] as int?) ?? 0,
      );
    }
    await _fileEncryption.deleteFilesNotIn(activeAttachmentPaths);

    return BackupSummary(
      projectsCount: projectsJson.length,
      tasksCount: tasksJson.where((t) => t['parentTaskId'] == null).length,
      notesCount: notesJson.length,
      attachmentsCount: restoredAttachments.length,
    );
  }

  List<_JsonMap> _listOfMaps(dynamic raw) {
    if (raw is! List) return const [];
    return raw.whereType<_JsonMap>().toList();
  }

  DateTime? _parseNullableDate(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}