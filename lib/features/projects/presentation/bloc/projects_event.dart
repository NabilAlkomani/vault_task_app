import 'package:equatable/equatable.dart';

sealed class ProjectsEvent extends Equatable {
  const ProjectsEvent();

  @override
  List<Object?> get props => [];
}

final class ProjectsSubscriptionRequested extends ProjectsEvent {
  const ProjectsSubscriptionRequested();
}

final class ProjectAdded extends ProjectsEvent {
  final String name;
  final String colorHex;
  final int iconCode;

  const ProjectAdded({
    required this.name,
    required this.colorHex,
    required this.iconCode,
  });

  @override
  List<Object> get props => [name, colorHex, iconCode];
}

final class ProjectDeleted extends ProjectsEvent {
  final String projectId;

  const ProjectDeleted(this.projectId);

  @override
  List<Object> get props => [projectId];
}
