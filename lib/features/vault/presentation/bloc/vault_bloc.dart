import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';
import 'package:vault_task_app/features/vault/domain/usecases/note_usecases.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_event.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_state.dart';

class VaultBloc extends Bloc<VaultEvent, VaultState> {
  final WatchNotesUseCase _watchNotes;
  final SaveNoteUseCase _saveNote;
  final TogglePinNoteUseCase _togglePinNote;
  final DeleteNoteUseCase _deleteNote;

  VaultBloc({
    required this._watchNotes,
    required this._saveNote,
    required this._togglePinNote,
    required this._deleteNote,
  }) : super(const VaultState()) {
    on<VaultSubscriptionRequested>(_onSubscriptionRequested);
    on<NoteSaved>(_onNoteSaved);
    on<NotePinToggled>(_onNotePinToggled);
    on<NoteDeleted>(_onNoteDeleted);
  }

  Future<void> _onSubscriptionRequested(
    VaultSubscriptionRequested event,
    Emitter<VaultState> emit,
  ) async {
    emit(state.copyWith(status: VaultStatus.loading));

    await emit.forEach<Either<Failure, List<NoteEntity>>>(
      _watchNotes(),
      onData: (result) => result.fold(
        (failure) => state.copyWith(
          status: VaultStatus.failure,
          errorMessage: failure.message,
        ),
        (notes) => state.copyWith(
          status: VaultStatus.loaded,
          notes: notes,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onNoteSaved(NoteSaved event, Emitter<VaultState> emit) async {
    final result = await _saveNote(
      SaveNoteParams(
        existingNote: event.existingNote,
        title: event.title,
        contentJson: event.contentJson,
        plainText: event.plainText,
        projectId: event.projectId,
        isPinned: event.isPinned,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onNotePinToggled(
    NotePinToggled event,
    Emitter<VaultState> emit,
  ) async {
    final result = await _togglePinNote(
      TogglePinNoteParams(noteId: event.noteId, isPinned: event.isPinned),
    );

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  Future<void> _onNoteDeleted(
    NoteDeleted event,
    Emitter<VaultState> emit,
  ) async {
    final result = await _deleteNote(event.noteId);

    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }
}
