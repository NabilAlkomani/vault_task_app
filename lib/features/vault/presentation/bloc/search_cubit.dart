import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/features/vault/domain/entities/search_result_entity.dart';
import 'package:vault_task_app/features/vault/domain/usecases/search_vault.dart';

class SearchState extends Equatable {
  final String query;
  final bool isLoading;
  final List<SearchResultEntity> results;
  final String? errorMessage;

  const SearchState({
    this.query = '',
    this.isLoading = false,
    this.results = const [],
    this.errorMessage,
  });

  SearchState copyWith({
    String? query,
    bool? isLoading,
    List<SearchResultEntity>? results,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SearchState(
      query: query ?? this.query,
      isLoading: isLoading ?? this.isLoading,
      results: results ?? this.results,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [query, isLoading, results, errorMessage];
}

class SearchCubit extends Cubit<SearchState> {
  final SearchVaultUseCase _searchVault;
  Timer? _debounce;

  SearchCubit(this._searchVault) : super(const SearchState());

  void onQueryChanged(String query) {
    _debounce?.cancel();

    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      emit(const SearchState());
      return;
    }

    emit(state.copyWith(query: query, isLoading: true, clearError: true));

    _debounce = Timer(const Duration(milliseconds: 220), () async {
      final result = await _searchVault(trimmed);
      if (isClosed) return;

      result.fold(
        (failure) => emit(
          state.copyWith(isLoading: false, errorMessage: failure.message),
        ),
        (items) => emit(
          state.copyWith(isLoading: false, results: items, clearError: true),
        ),
      );
    });
  }

  void clear() {
    _debounce?.cancel();
    emit(const SearchState());
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
