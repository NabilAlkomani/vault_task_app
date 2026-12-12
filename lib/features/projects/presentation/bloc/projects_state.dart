import 'package:equatable/equatable.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';

enum ProjectsStatus { initial, loading, loaded, failure }

class ProjectsState extends Equatable {
  final ProjectsStatus status;
  final List<ProjectEntity> projects;
  final String? errorMessage;

  const ProjectsState({
    this.status = ProjectsStatus.initial,
    this.projects = const [],
    this.errorMessage,
  });

  Map<String, ProjectEntity> get projectsById => {
    for (final project in projects) project.id: project,
  };

  ProjectsState copyWith({
    ProjectsStatus? status,
    List<ProjectEntity>? projects,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProjectsState(
      status: status ?? this.status,
      projects: projects ?? this.projects,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, projects, errorMessage];
}
