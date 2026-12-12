import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/features/vault/domain/entities/attachment_entity.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';

extension NoteRecordMapper on NoteRecord {
  NoteEntity toEntity() {
    return NoteEntity(
      id: id,
      projectId: projectId,
      title: title,
      contentJson: contentJson,
      plainText: plainText,
      isPinned: isPinned,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}

extension NoteEntityMapper on NoteEntity {
  NotesCompanion toCompanion() {
    return NotesCompanion(
      id: Value(id),
      projectId: Value(projectId),
      title: Value(title),
      contentJson: Value(contentJson),
      plainText: Value(plainText),
      isPinned: Value(isPinned),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }
}

extension AttachmentRecordMapper on AttachmentRecord {
  AttachmentEntity toEntity() {
    return AttachmentEntity(
      id: id,
      taskId: taskId,
      noteId: noteId,
      originalName: originalName,
      mimeType: mimeType,
      sizeBytes: sizeBytes,
      localEncryptedPath: localEncryptedPath,
      thumbnailEncryptedPath: thumbnailEncryptedPath,
      encryptionIv: encryptionIv,
      sha256Hash: sha256Hash,
      createdAt: createdAt,
    );
  }
}

extension AttachmentEntityMapper on AttachmentEntity {
  AttachmentsCompanion toCompanion() {
    return AttachmentsCompanion(
      id: Value(id),
      taskId: Value(taskId),
      noteId: Value(noteId),
      originalName: Value(originalName),
      mimeType: Value(mimeType),
      sizeBytes: Value(sizeBytes),
      localEncryptedPath: Value(localEncryptedPath),
      thumbnailEncryptedPath: Value(thumbnailEncryptedPath),
      encryptionIv: Value(encryptionIv),
      sha256Hash: Value(sha256Hash),
      createdAt: Value(createdAt),
    );
  }
}
