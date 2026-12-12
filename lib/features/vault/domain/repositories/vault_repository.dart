import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/vault/domain/entities/attachment_entity.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';
import 'package:vault_task_app/features/vault/domain/entities/search_result_entity.dart';

abstract interface class VaultRepository {
  Stream<Either<Failure, List<NoteEntity>>> watchNotes();
  Future<Either<Failure, NoteEntity>> saveNote(NoteEntity note);
  Future<Either<Failure, Unit>> togglePinNote({
    required String noteId,
    required bool isPinned,
  });
  Future<Either<Failure, Unit>> deleteNote(String noteId);

  Stream<Either<Failure, List<AttachmentEntity>>> watchAttachments({
    String? noteId,
    String? taskId,
  });
  Future<Either<Failure, AttachmentEntity>> attachEncryptedFile({
    required String attachmentId,
    required String sourcePath,
    required String originalName,
    String? noteId,
    String? taskId,
  });
  Future<Either<Failure, Uint8List>> decryptAttachment(
    AttachmentEntity attachment,
  );
  Future<Either<Failure, Unit>> deleteAttachment(AttachmentEntity attachment);

  Future<Either<Failure, List<SearchResultEntity>>> searchAll(String query);
}
