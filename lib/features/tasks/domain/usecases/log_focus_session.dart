import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class LogFocusSessionParams extends Equatable {
  final String taskId;
  final DateTime startedAt;
  final int durationSeconds;
  final bool wasCompleted;

  const LogFocusSessionParams({
    required this.taskId,
    required this.startedAt,
    required this.durationSeconds,
    this.wasCompleted = true,
  });

  @override
  List<Object> get props => [taskId, startedAt, durationSeconds, wasCompleted];
}

class LogFocusSessionUseCase implements UseCase<Unit, LogFocusSessionParams> {
  final TaskRepository _repository;
  final Uuid _uuid;

  const LogFocusSessionUseCase(this._repository, this._uuid);

  @override
  Future<Either<Failure, Unit>> call(LogFocusSessionParams params) async {
    if (params.durationSeconds <= 0) {
      return const Left(ValidationFailure('مدة جلسة التركيز غير صالحة'));
    }

    return _repository.logFocusSession(
      sessionId: _uuid.v4(),
      taskId: params.taskId,
      startedAt: params.startedAt,
      durationSeconds: params.durationSeconds,
      wasCompleted: params.wasCompleted,
    );
  }
}
