import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/core/security/encryption_key_service.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // 1. Security & Utilities
  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(aOptions: AndroidOptions()),
  );
  sl.registerLazySingleton<EncryptionKeyService>(
    () => EncryptionKeyService(sl()),
  );
  sl.registerLazySingleton<Uuid>(() => const Uuid());

  // 2. Encrypted Local Database
  final dbKey = await sl<EncryptionKeyService>().getOrCreateDatabaseKey();
  sl.registerSingleton<AppDatabase>(
    AppDatabase.encrypted(encryptionKey: dbKey),
  );

  // 3. Features (Tasks, Notes, Backup) - سيتم تسجيلها هنا في الخطوة القادمة
}
