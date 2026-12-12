import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class CreateTaskParams extends Equatable {
  final String title;
  final String? description;
  final String? projectId;
  final String? parentTaskId;
  final TaskPriority priority;
  final DateTime? dueDate;
  final int? estimatedMinutes;

  const CreateTaskParams({
    required this.title,
    this.description,
    this.projectId,
    this.parentTaskId,
    this.priority = TaskPriority.medium,
    this.dueDate,
    this.estimatedMinutes,
  });

  @override
  List<Object?> get props => [
    title,
    description,
    projectId,
    parentTaskId,
    priority,
    dueDate,
    estimatedMinutes,
  ];
}

class CreateTaskUseCase implements UseCase<Unit, CreateTaskParams> {
  final TaskRepository _repository;
  final Uuid _uuid;

  const CreateTaskUseCase(this._repository, this._uuid);

  @override
  Future<Either<Failure, Unit>> call(CreateTaskParams params) async {
    final trimmedTitle = params.title.trim();
    if (trimmedTitle.isEmpty) {
      return const Left(
        ValidationFailure('عنوان المهمة لا يمكن أن يكون فارغاً'),
      );
    }

    if (params.estimatedMinutes != null && params.estimatedMinutes! <= 0) {
      return const Left(
        ValidationFailure('المدة المحددة يجب أن تكون أكبر من صفر'),
      );
    }

    final now = DateTime.now();
    final trimmedDesc = params.description?.trim();
    final task = TaskEntity(
      id: _uuid.v4(),
      projectId: params.projectId,
      parentTaskId: params.parentTaskId,
      title: trimmedTitle,
      description: (trimmedDesc == null || trimmedDesc.isEmpty)
          ? null
          : trimmedDesc,
      status: TaskStatus.todo,
      priority: params.priority,
      dueDate: params.dueDate,
      estimatedMinutes: params.estimatedMinutes,
      createdAt: now,
      updatedAt: now,
    );

    return _repository.createTask(task);
  }
}
