import 'package:equatable/equatable.dart';

class ProjectEntity extends Equatable {
  final String id;
  final String name;
  final String colorHex;
  final int iconCode;
  final bool isArchived;
  final DateTime createdAt;
  final DateTime updatedAt;

  const ProjectEntity({
    required this.id,
    required this.name,
    required this.colorHex,
    required this.iconCode,
    this.isArchived = false,
    required this.createdAt,
    required this.updatedAt,
  });

  @override
  List<Object> get props => [
    id,
    name,
    colorHex,
    iconCode,
    isArchived,
    createdAt,
    updatedAt,
  ];
}
