import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class UpdateTaskUseCase implements UseCase<Unit, TaskEntity> {
  final TaskRepository _repository;

  const UpdateTaskUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(TaskEntity task) async {
    final trimmedTitle = task.title.trim();
    if (trimmedTitle.isEmpty) {
      return const Left(
        ValidationFailure('عنوان المهمة لا يمكن أن يكون فارغاً'),
      );
    }

    if (task.estimatedMinutes != null && task.estimatedMinutes! <= 0) {
      return const Left(
        ValidationFailure('المدة المحددة يجب أن تكون أكبر من صفر'),
      );
    }

    final trimmedDesc = task.description?.trim();
    final updated = task.copyWith(
      title: trimmedTitle,
      description: trimmedDesc,
      clearDescription: trimmedDesc == null || trimmedDesc.isEmpty,
      updatedAt: DateTime.now(),
    );

    return _repository.updateTask(updated);
  }
}
