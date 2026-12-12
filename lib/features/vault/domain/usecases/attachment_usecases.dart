import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/usecases/usecase.dart';
import 'package:vault_task_app/features/vault/domain/entities/attachment_entity.dart';
import 'package:vault_task_app/features/vault/domain/repositories/vault_repository.dart';

class WatchAttachmentsUseCase {
  final VaultRepository _repository;

  const WatchAttachmentsUseCase(this._repository);

  Stream<Either<Failure, List<AttachmentEntity>>> call({
    String? noteId,
    String? taskId,
  }) {
    return _repository.watchAttachments(noteId: noteId, taskId: taskId);
  }
}

class AttachEncryptedFileParams extends Equatable {
  final String sourcePath;
  final String originalName;
  final String? noteId;
  final String? taskId;

  const AttachEncryptedFileParams({
    required this.sourcePath,
    required this.originalName,
    this.noteId,
    this.taskId,
  });

  @override
  List<Object?> get props => [sourcePath, originalName, noteId, taskId];
}

class AttachEncryptedFileUseCase
    implements UseCase<AttachmentEntity, AttachEncryptedFileParams> {
  final VaultRepository _repository;
  final Uuid _uuid;

  const AttachEncryptedFileUseCase(this._repository, this._uuid);

  @override
  Future<Either<Failure, AttachmentEntity>> call(
    AttachEncryptedFileParams params,
  ) async {
    if (params.noteId == null && params.taskId == null) {
      return const Left(
        ValidationFailure('يجب ربط المرفق بمهمة أو بمقالة محددة'),
      );
    }

    return _repository.attachEncryptedFile(
      attachmentId: _uuid.v4(),
      sourcePath: params.sourcePath,
      originalName: params.originalName,
      noteId: params.noteId,
      taskId: params.taskId,
    );
  }
}

class DecryptAttachmentUseCase implements UseCase<Uint8List, AttachmentEntity> {
  final VaultRepository _repository;

  const DecryptAttachmentUseCase(this._repository);

  @override
  Future<Either<Failure, Uint8List>> call(AttachmentEntity attachment) {
    return _repository.decryptAttachment(attachment);
  }
}

class DeleteAttachmentUseCase implements UseCase<Unit, AttachmentEntity> {
  final VaultRepository _repository;

  const DeleteAttachmentUseCase(this._repository);

  @override
  Future<Either<Failure, Unit>> call(AttachmentEntity attachment) {
    return _repository.deleteAttachment(attachment);
  }
}
