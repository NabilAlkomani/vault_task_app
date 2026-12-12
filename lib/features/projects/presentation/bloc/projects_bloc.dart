import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/domain/usecases/create_project.dart';
import 'package:vault_task_app/features/projects/domain/usecases/delete_project.dart';
import 'package:vault_task_app/features/projects/domain/usecases/watch_projects.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_event.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_state.dart';

class ProjectsBloc extends Bloc<ProjectsEvent, ProjectsState> {
  final WatchProjectsUseCase _watchProjects;
  final CreateProjectUseCase _createProject;
  final DeleteProjectUseCase _deleteProject;

  ProjectsBloc({
    required this._watchProjects,
    required this._createProject,
    required this._deleteProject,
  }) : super(const ProjectsState()) {
    on<ProjectsSubscriptionRequested>(_onSubscriptionRequested);
    on<ProjectAdded>(_onProjectAdded);
    on<ProjectDeleted>(_onProjectDeleted);
  }

  Future<void> _onSubscriptionRequested(
    ProjectsSubscriptionRequested event,
    Emitter<ProjectsState> emit,
  ) async {
    emit(state.copyWith(status: ProjectsStatus.loading));

    await emit.forEach<Either<Failure, List<ProjectEntity>>>(
      _watchProjects(),
      onData: (result) => result.fold(
        (failure) => state.copyWith(
          status: ProjectsStatus.failure,
          errorMessage: failure.message,
        ),
        (projects) => state.copyWith(
          status: ProjectsStatus.loaded,
          projects: projects,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onProjectAdded(
    ProjectAdded event,
    Emitter<ProjectsState> emit,
  ) async {
    final result = await _createProject(
      CreateProjectParams(
        name: event.name,
        colorHex: event.colorHex,
        iconCode: event.iconCode,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onProjectDeleted(
    ProjectDeleted event,
    Emitter<ProjectsState> emit,
  ) async {
    final result = await _deleteProject(event.projectId);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }
}
