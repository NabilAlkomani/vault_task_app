import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/vault/domain/entities/search_result_entity.dart';
import 'package:vault_task_app/features/vault/domain/repositories/vault_repository.dart';

class SearchVaultUseCase implements UseCase<List<SearchResultEntity>, String> {
  final VaultRepository _repository;

  const SearchVaultUseCase(this._repository);

  @override
  Future<Either<Failure, List<SearchResultEntity>>> call(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const Right([]);
    return _repository.searchAll(trimmed);
  }
}
