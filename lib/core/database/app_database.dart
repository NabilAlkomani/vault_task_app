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
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON;');
    },
  );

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
