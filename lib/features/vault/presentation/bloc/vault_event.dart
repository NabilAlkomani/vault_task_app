import 'package:equatable/equatable.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';

sealed class VaultEvent extends Equatable {
  const VaultEvent();

  @override
  List<Object?> get props => [];
}

final class VaultSubscriptionRequested extends VaultEvent {
  const VaultSubscriptionRequested();
}

final class NoteSaved extends VaultEvent {
  final NoteEntity? existingNote;
  final String title;
  final String contentJson;
  final String plainText;
  final String? projectId;
  final bool isPinned;

  const NoteSaved({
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

final class NotePinToggled extends VaultEvent {
  final String noteId;
  final bool isPinned;

  const NotePinToggled({required this.noteId, required this.isPinned});

  @override
  List<Object> get props => [noteId, isPinned];
}

final class NoteDeleted extends VaultEvent {
  final String noteId;

  const NoteDeleted(this.noteId);

  @override
  List<Object> get props => [noteId];
}
