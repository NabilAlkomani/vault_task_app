import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/core/notifications/notification_service.dart';
import 'package:vault_task_app/core/security/encryption_key_service.dart';
import 'package:vault_task_app/core/security/file_encryption_service.dart';
import 'package:vault_task_app/features/projects/data/datasources/project_local_datasource.dart';
import 'package:vault_task_app/features/projects/data/repositories/project_repository_impl.dart';
import 'package:vault_task_app/features/projects/domain/repositories/project_repository.dart';
import 'package:vault_task_app/features/projects/domain/usecases/create_project.dart';
import 'package:vault_task_app/features/projects/domain/usecases/delete_project.dart';
import 'package:vault_task_app/features/projects/domain/usecases/watch_projects.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/notifications_cubit.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:vault_task_app/features/tasks/data/datasources/task_local_datasource.dart';
import 'package:vault_task_app/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/create_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/delete_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/log_focus_session.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/manage_task_dependency.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/toggle_task_status.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/update_task.dart';
import 'package:vault_task_app/features/tasks/domain/usecases/watch_tasks.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/vault/data/datasources/vault_local_datasource.dart';
import 'package:vault_task_app/features/vault/data/repositories/vault_repository_impl.dart';
import 'package:vault_task_app/features/vault/domain/repositories/vault_repository.dart';
import 'package:vault_task_app/features/vault/domain/usecases/attachment_usecases.dart';
import 'package:vault_task_app/features/vault/domain/usecases/note_usecases.dart';
import 'package:vault_task_app/features/vault/domain/usecases/search_vault.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/attachments_cubit.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/search_cubit.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';
import 'package:vault_task_app/core/stats/lifetime_stats_service.dart';
import 'package:vault_task_app/core/security/backup_crypto_service.dart';
import 'package:vault_task_app/features/backup/data/services/google_drive_backup_service.dart';
import 'package:vault_task_app/features/backup/data/services/local_backup_service.dart';
import 'package:vault_task_app/features/backup/presentation/bloc/backup_cubit.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // 1. Storage, Preferences & Utilities (يجب أن يكون SharedPreferences أولاً)
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  sl.registerLazySingleton<FlutterSecureStorage>(
    () => const FlutterSecureStorage(aOptions: AndroidOptions()),
  );
  final appLockService = AppLockService(sl(), sl());
  await appLockService.init();
  sl.registerSingleton<AppLockService>(appLockService);
  sl.registerLazySingleton<EncryptionKeyService>(
    () => EncryptionKeyService(sl()),
  );
  sl.registerLazySingleton<Uuid>(() => const Uuid());

  // 2. Settings & Notifications
  sl.registerLazySingleton<ThemeCubit>(() => ThemeCubit(sl()));
  sl.registerSingleton<LifetimeStatsService>(LifetimeStatsService(sl()));
  final notificationService = NotificationService(sl());
  await notificationService.init();
  sl.registerSingleton<NotificationService>(notificationService);
  sl.registerLazySingleton<NotificationsCubit>(() => NotificationsCubit(sl()));

  // 3. Encrypted Local Database & Encrypted File Storage
  final keyService = sl<EncryptionKeyService>();
  final dbKey = await keyService.getOrCreateDatabaseKey();
  final fileKeyBytes = await keyService.getOrCreateFileKeyBytes();

  sl.registerSingleton<AppDatabase>(
    AppDatabase.encrypted(encryptionKey: dbKey),
  );
  sl.registerSingleton<FileEncryptionService>(
    FileEncryptionService(fileKeyBytes),
  );

  // 4. Feature: Tasks
  sl.registerLazySingleton<TaskLocalDataSource>(
    () => TaskLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<TaskRepository>(() => TaskRepositoryImpl(sl()));
  sl.registerLazySingleton(() => WatchTasksUseCase(sl()));
  sl.registerLazySingleton(() => CreateTaskUseCase(sl(), sl()));
  sl.registerLazySingleton(() => UpdateTaskUseCase(sl()));
  sl.registerLazySingleton(() => ToggleTaskStatusUseCase(sl()));
  sl.registerLazySingleton(() => DeleteTaskUseCase(sl()));
  sl.registerLazySingleton(() => WatchAllDependenciesUseCase(sl()));
  sl.registerLazySingleton(() => AddTaskDependencyUseCase(sl()));
  sl.registerLazySingleton(() => RemoveTaskDependencyUseCase(sl()));
  sl.registerLazySingleton(() => LogFocusSessionUseCase(sl(), sl()));
  sl.registerFactory(
    () => TasksBloc(
      watchTasks: sl(),
      createTask: sl(),
      updateTask: sl(),
      toggleTaskStatus: sl(),
      deleteTask: sl(),
      watchAllDependencies: sl(),
      addDependency: sl(),
      removeDependency: sl(),
      logFocusSession: sl(),
      notificationService: sl(),
      lifetimeStats: sl(),
    ),
  );

  // 5. Feature: Projects
  sl.registerLazySingleton<ProjectLocalDataSource>(
    () => ProjectLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<ProjectRepository>(
    () => ProjectRepositoryImpl(sl()),
  );
  sl.registerLazySingleton(() => WatchProjectsUseCase(sl()));
  sl.registerLazySingleton(() => CreateProjectUseCase(sl(), sl()));
  sl.registerLazySingleton(() => DeleteProjectUseCase(sl()));
  sl.registerFactory(
    () => ProjectsBloc(
      watchProjects: sl(),
      createProject: sl(),
      deleteProject: sl(),
    ),
  );

  // 6. Feature: Vault (Notes, Attachments, Search)
  sl.registerLazySingleton<VaultLocalDataSource>(
    () => VaultLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<VaultRepository>(
    () => VaultRepositoryImpl(sl(), sl()),
  );
  sl.registerLazySingleton(() => WatchNotesUseCase(sl()));
  sl.registerLazySingleton(() => SaveNoteUseCase(sl(), sl()));
  sl.registerLazySingleton(() => TogglePinNoteUseCase(sl()));
  sl.registerLazySingleton(() => DeleteNoteUseCase(sl()));
  sl.registerLazySingleton(() => WatchAttachmentsUseCase(sl()));
  sl.registerLazySingleton(() => AttachEncryptedFileUseCase(sl(), sl()));
  sl.registerLazySingleton(() => DecryptAttachmentUseCase(sl()));
  sl.registerLazySingleton(() => DeleteAttachmentUseCase(sl()));
  sl.registerLazySingleton(() => SearchVaultUseCase(sl()));
  sl.registerFactory(
    () => VaultBloc(
      watchNotes: sl(),
      saveNote: sl(),
      togglePinNote: sl(),
      deleteNote: sl(),
    ),
  );
  sl.registerFactory(() => SearchCubit(sl()));
  sl.registerFactory(
    () => AttachmentsCubit(
      watchAttachments: sl(),
      attachEncryptedFile: sl(),
      decryptAttachment: sl(),
      deleteAttachment: sl(),
    ),
  );
  // 7. Feature: Backup & Cloud Sync
  sl.registerLazySingleton<BackupCryptoService>(
    () => const BackupCryptoService(),
  );
  sl.registerLazySingleton<LocalBackupService>(
    () => LocalBackupService(
      db: sl(),
      fileEncryption: sl(),
      crypto: sl(),
      lifetimeStats: sl(),
      prefs: sl(),
    ),
  );
  sl.registerLazySingleton<GoogleDriveBackupService>(
    () => GoogleDriveBackupService(),
  );
  sl.registerFactory(() => BackupCubit(localBackup: sl(), driveBackup: sl()));
}
