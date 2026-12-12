import 'dart:collection';

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/tasks/domain/repositories/task_repository.dart';

class WatchAllDependenciesUseCase {
  final TaskRepository _repository;

  const WatchAllDependenciesUseCase(this._repository);

  Stream<Either<Failure, Map<String, List<String>>>> call() {
    return _repository.watchAllDependencies();
  }
}

class AddTaskDependencyParams extends Equatable {
  final String taskId;
  final String dependsOnTaskId;
  final Map<String, List<String>> existingDependencies;

  const AddTaskDependencyParams({
    required this.taskId,
    required this.dependsOnTaskId,
    required this.existingDependencies,
  });

  @override
  List<Object> get props => [taskId, dependsOnTaskId, existingDependencies];
}

class AddTaskDependencyUseCase
    implements UseCase<Unit, AddTaskDependencyParams> {
  final TaskRepository _repository;

  const AddTaskDependencyUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(AddTaskDependencyParams params) async {
    if (params.taskId == params.dependsOnTaskId) {
      return const Left(ValidationFailure('لا يمكن للمهمة أن تعتمد على نفسها'));
    }

    if (_createsCycle(
      taskId: params.taskId,
      dependsOnTaskId: params.dependsOnTaskId,
      graph: params.existingDependencies,
    )) {
      return const Left(
        ValidationFailure('لا يمكن إنشاء اعتمادية دائرية بين المهام'),
      );
    }

    return _repository.addDependency(
      taskId: params.taskId,
      dependsOnTaskId: params.dependsOnTaskId,
    );
  }

  bool _createsCycle({
    required String taskId,
    required String dependsOnTaskId,
    required Map<String, List<String>> graph,
  }) {
    final visited = <String>{};
    final queue = Queue<String>()..add(dependsOnTaskId);

    while (queue.isNotEmpty) {
      final current = queue.removeFirst();
      if (current == taskId) return true;
      if (!visited.add(current)) continue;

      final nextDeps = graph[current] ?? const [];
      for (final dep in nextDeps) {
        if (!visited.contains(dep)) {
          queue.add(dep);
        }
      }
    }
    return false;
  }
}

class RemoveTaskDependencyParams extends Equatable {
  final String taskId;
  final String dependsOnTaskId;

  const RemoveTaskDependencyParams({
    required this.taskId,
    required this.dependsOnTaskId,
  });

  @override
  List<Object> get props => [taskId, dependsOnTaskId];
}

class RemoveTaskDependencyUseCase
    implements UseCase<Unit, RemoveTaskDependencyParams> {
  final TaskRepository _repository;

  const RemoveTaskDependencyUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(RemoveTaskDependencyParams params) {
    return _repository.removeDependency(
      taskId: params.taskId,
      dependsOnTaskId: params.dependsOnTaskId,
    );
  }
}
