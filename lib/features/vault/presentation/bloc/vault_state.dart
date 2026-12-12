import 'package:equatable/equatable.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';

enum VaultStatus { initial, loading, loaded, failure }

class VaultState extends Equatable {
  final VaultStatus status;
  final List<NoteEntity> notes;
  final String? errorMessage;

  const VaultState({
    this.status = VaultStatus.initial,
    this.notes = const [],
    this.errorMessage,
  });

  NoteEntity? noteById(String id) {
    for (final note in notes) {
      if (note.id == id) return note;
    }
    return null;
  }

  VaultState copyWith({
    VaultStatus? status,
    List<NoteEntity>? notes,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VaultState(
      status: status ?? this.status,
      notes: notes ?? this.notes,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, notes, errorMessage];
}
