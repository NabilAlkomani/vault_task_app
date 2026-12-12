import 'package:equatable/equatable.dart';

enum TaskStatus {
  todo('todo'),
  inProgress('in_progress'),
  done('done'),
  archived('archived');

  final String value;
  const TaskStatus(this.value);

  static TaskStatus fromString(String value) {
    return TaskStatus.values.firstWhere(
      (s) => s.value == value,
      orElse: () => TaskStatus.todo,
    );
  }
}

enum TaskPriority {
  low(1, 'منخفضة'),
  medium(2, 'متوسطة'),
  high(3, 'عالية'),
  urgent(4, 'عاجلة');

  final int level;
  final String label;
  const TaskPriority(this.level, this.label);

  static TaskPriority fromLevel(int level) {
    return TaskPriority.values.firstWhere(
      (p) => p.level == level,
      orElse: () => TaskPriority.medium,
    );
  }
}

class TaskEntity extends Equatable {
  final String id;
  final String? projectId;
  final String? parentTaskId;
  final String title;
  final String? description;
  final TaskStatus status;
  final TaskPriority priority;
  final DateTime? dueDate;
  final int? estimatedMinutes;
  final int actualMinutes;
  final DateTime createdAt;
  final DateTime updatedAt;

  const TaskEntity({
    required this.id,
    this.projectId,
    this.parentTaskId,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.estimatedMinutes,
    this.actualMinutes = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCompleted => status == TaskStatus.done;

  TaskEntity copyWith({
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    DateTime? dueDate,
    int? estimatedMinutes,
    int? actualMinutes,
    DateTime? updatedAt,
  }) {
    return TaskEntity(
      id: id,
      projectId: projectId,
      parentTaskId: parentTaskId,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      dueDate: dueDate ?? this.dueDate,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      actualMinutes: actualMinutes ?? this.actualMinutes,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    projectId,
    parentTaskId,
    title,
    description,
    status,
    priority,
    dueDate,
    estimatedMinutes,
    actualMinutes,
    createdAt,
    updatedAt,
  ];
}
