import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/domain/repositories/project_repository.dart';

class CreateProjectParams extends Equatable {
  final String name;
  final String colorHex;
  final int iconCode;

  const CreateProjectParams({
    required this.name,
    this.colorHex = '#6366F1',
    this.iconCode = 0xe2c7,
  });

  @override
  List<Object> get props => [name, colorHex, iconCode];
}

class CreateProjectUseCase implements UseCase<Unit, CreateProjectParams> {
  final ProjectRepository _repository;
  final Uuid _uuid;

  const CreateProjectUseCase(this._repository, this._uuid);

  @override
  Future<Either<Failure, Unit>> call(CreateProjectParams params) async {
    final trimmedName = params.name.trim();
    if (trimmedName.isEmpty) {
      return const Left(
        ValidationFailure('اسم المشروع لا يمكن أن يكون فارغاً'),
      );
    }

    final now = DateTime.now();
    final project = ProjectEntity(
      id: _uuid.v4(),
      name: trimmedName,
      colorHex: params.colorHex,
      iconCode: params.iconCode,
      createdAt: now,
      updatedAt: now,
    );

    return _repository.createProject(project);
  }
}
