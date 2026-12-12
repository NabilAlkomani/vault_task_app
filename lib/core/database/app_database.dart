import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:vault_task_app/core/database/tables.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Projects,
    Tasks,
    TaskDependencies,
    Notes,
    Attachments,
    Tags,
    EntityTags,
    FocusSessions,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  factory AppDatabase.encrypted({required String encryptionKey}) {
    return AppDatabase(_openEncryptedConnection(encryptionKey));
  }

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createFtsSearchStructures();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await _createFtsSearchStructures();
        await _rebuildFtsIndex();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

  Future<void> _createFtsSearchStructures() async {
    await customStatement('''
      CREATE VIRTUAL TABLE IF NOT EXISTS fts_search USING fts5(
        entity_id UNINDEXED,
        entity_type UNINDEXED,
        title,
        body,
        tokenize = 'unicode61 remove_diacritics 2'
      );
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS tasks_fts_ai AFTER INSERT ON tasks BEGIN
        INSERT INTO fts_search(entity_id, entity_type, title, body)
        VALUES (new.id, 'task', new.title, COALESCE(new.description, ''));
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS tasks_fts_au AFTER UPDATE OF title, description ON tasks BEGIN
        DELETE FROM fts_search WHERE entity_id = old.id AND entity_type = 'task';
        INSERT INTO fts_search(entity_id, entity_type, title, body)
        VALUES (new.id, 'task', new.title, COALESCE(new.description, ''));
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS tasks_fts_ad AFTER DELETE ON tasks BEGIN
        DELETE FROM fts_search WHERE entity_id = old.id AND entity_type = 'task';
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS notes_fts_ai AFTER INSERT ON notes BEGIN
        INSERT INTO fts_search(entity_id, entity_type, title, body)
        VALUES (new.id, 'note', new.title, COALESCE(new.plain_text, ''));
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS notes_fts_au AFTER UPDATE OF title, plain_text ON notes BEGIN
        DELETE FROM fts_search WHERE entity_id = old.id AND entity_type = 'note';
        INSERT INTO fts_search(entity_id, entity_type, title, body)
        VALUES (new.id, 'note', new.title, COALESCE(new.plain_text, ''));
      END;
    ''');

    await customStatement('''
      CREATE TRIGGER IF NOT EXISTS notes_fts_ad AFTER DELETE ON notes BEGIN
        DELETE FROM fts_search WHERE entity_id = old.id AND entity_type = 'note';
      END;
    ''');
  }

  Future<void> _rebuildFtsIndex() async {
    await customStatement('DELETE FROM fts_search;');
    await customStatement('''
      INSERT INTO fts_search(entity_id, entity_type, title, body)
      SELECT id, 'task', title, COALESCE(description, '') FROM tasks;
    ''');
    await customStatement('''
      INSERT INTO fts_search(entity_id, entity_type, title, body)
      SELECT id, 'note', title, COALESCE(plain_text, '') FROM notes;
    ''');
  }

  /// يتحقق وقت التشغيل من اسم وإصدار محرك التشفير النشط
  Future<String?> getCipherVersion() async {
    final cipherRows = await customSelect('PRAGMA cipher;').get();
    final versionRows = await customSelect('PRAGMA cipher_version;').get();

    final cipher = cipherRows.isNotEmpty
        ? cipherRows.first.data.values.first?.toString()
        : null;
    final version = versionRows.isNotEmpty
        ? versionRows.first.data.values.first?.toString()
        : null;

    if (cipher != null && cipher.isNotEmpty) {
      return version != null && version.isNotEmpty
          ? '$cipher ($version)'
          : cipher;
    }
    if (version != null && version.isNotEmpty) {
      return version;
    }
    return null;
  }
}

LazyDatabase _openEncryptedConnection(String encryptionKey) {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'vault_task.db'));

    return NativeDatabase.createInBackground(
      file,
      setup: (rawDb) {
        final cipherCheck = rawDb.select('PRAGMA cipher;');
        final versionCheck = rawDb.select('PRAGMA cipher_version;');
        final isEncryptedEngine =
            (cipherCheck.isNotEmpty &&
                cipherCheck.first.values.first.toString().isNotEmpty) ||
            (versionCheck.isNotEmpty &&
                versionCheck.first.values.first.toString().isNotEmpty);

        if (!isEncryptedEngine) {
          throw StateError(
            'فشل تحميل محرك التشفير sqlite3mc — تم إيقاف فتح قاعدة البيانات لحماية البيانات.',
          );
        }

        rawDb.execute("PRAGMA key = '$encryptionKey';");
      },
    );
  });
}
