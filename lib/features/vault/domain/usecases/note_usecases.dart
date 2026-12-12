import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';
import 'package:vault_task_app/features/vault/domain/repositories/vault_repository.dart';

class WatchNotesUseCase {
  final VaultRepository _repository;

  const WatchNotesUseCase(this._repository);

  Stream<Either<Failure, List<NoteEntity>>> call() {
    return _repository.watchNotes();
  }
}

class SaveNoteParams extends Equatable {
  final NoteEntity? existingNote;
  final String title;
  final String contentJson;
  final String plainText;
  final String? projectId;
  final bool isPinned;

  const SaveNoteParams({
    this.existingNote,
    required this.title,
    required this.contentJson,
    required this.plainText,
    this.projectId,
    this.isPinned = false,
  });

  @override
  List<Object?> get props => [
    existingNote,
    title,
    contentJson,
    plainText,
    projectId,
    isPinned,
  ];
}

class SaveNoteUseCase implements UseCase<NoteEntity, SaveNoteParams> {
  final VaultRepository _repository;
  final Uuid _uuid;

  const SaveNoteUseCase(this._repository, this._uuid);

  @override
  Future<Either<Failure, NoteEntity>> call(SaveNoteParams params) async {
    final trimmedTitle = params.title.trim();
    if (trimmedTitle.isEmpty) {
      return const Left(
        ValidationFailure('عنوان المقالة لا يمكن أن يكون فارغاً'),
      );
    }

    final now = DateTime.now();
    final note = params.existingNote != null
        ? params.existingNote!.copyWith(
            title: trimmedTitle,
            contentJson: params.contentJson,
            plainText: params.plainText.trim(),
            projectId: params.projectId,
            clearProjectId: params.projectId == null,
            isPinned: params.isPinned,
            updatedAt: now,
          )
        : NoteEntity(
            id: _uuid.v4(),
            projectId: params.projectId,
            title: trimmedTitle,
            contentJson: params.contentJson,
            plainText: params.plainText.trim(),
            isPinned: params.isPinned,
            createdAt: now,
            updatedAt: now,
          );

    return _repository.saveNote(note);
  }
}

class TogglePinNoteParams extends Equatable {
  final String noteId;
  final bool isPinned;

  const TogglePinNoteParams({required this.noteId, required this.isPinned});

  @override
  List<Object> get props => [noteId, isPinned];
}

class TogglePinNoteUseCase implements UseCase<Unit, TogglePinNoteParams> {
  final VaultRepository _repository;

  const TogglePinNoteUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(TogglePinNoteParams params) {
    return _repository.togglePinNote(
      noteId: params.noteId,
      isPinned: params.isPinned,
    );
  }
}

class DeleteNoteUseCase implements UseCase<Unit, String> {
  final VaultRepository _repository;

  const DeleteNoteUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(String noteId) {
    return _repository.deleteNote(noteId);
  }
}
