import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/core/security/encryption_key_service.dart';
import 'package:vault_task_app/features/projects/data/datasources/project_local_datasource.dart';
import 'package:vault_task_app/features/projects/data/repositories/project_repository_impl.dart';
import 'package:vault_task_app/features/projects/domain/repositories/project_repository.dart';
import 'package:vault_task_app/features/projects/domain/usecases/create_project.dart';
import 'package:vault_task_app/features/projects/domain/usecases/delete_project.dart';
import 'package:vault_task_app/features/projects/domain/usecases/watch_projects.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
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

  // 3. Feature: Tasks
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
    ),
  );

  // 4. Feature: Projects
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
}
