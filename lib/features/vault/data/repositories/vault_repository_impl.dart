import 'dart:async';
import 'dart:typed_data';

import 'package:fpdart/fpdart.dart';
import 'package:mime/mime.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/core/security/file_encryption_service.dart';
import 'package:vault_task_app/features/vault/data/datasources/vault_local_datasource.dart';
import 'package:vault_task_app/features/vault/data/models/vault_mappers.dart';
import 'package:vault_task_app/features/vault/domain/entities/attachment_entity.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';
import 'package:vault_task_app/features/vault/domain/entities/search_result_entity.dart';
import 'package:vault_task_app/features/vault/domain/repositories/vault_repository.dart';

class VaultRepositoryImpl implements VaultRepository {
  final VaultLocalDataSource _localDataSource;
  final FileEncryptionService _fileEncryptionService;

  const VaultRepositoryImpl(this._localDataSource, this._fileEncryptionService);

  @override
  Stream<Either<Failure, List<NoteEntity>>> watchNotes() {
    return _localDataSource.watchAllNotes().transform(
      StreamTransformer.fromHandlers(
        handleData: (records, sink) {
          sink.add(Right(records.map((r) => r.toEntity()).toList()));
        },
        handleError: (error, stackTrace, sink) {
          sink.add(Left(DatabaseFailure('فشل قراءة المقالات: $error')));
        },
      ),
    );
  }

  @override
  Future<Either<Failure, NoteEntity>> saveNote(NoteEntity note) async {
    try {
      await _localDataSource.upsertNote(note.toCompanion());
      return Right(note);
    } catch (e) {
      return Left(DatabaseFailure('فشل حفظ المقالة: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> togglePinNote({
    required String noteId,
    required bool isPinned,
  }) async {
    try {
      await _localDataSource.updateNotePinned(noteId, isPinned);
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل تحديث التثبيت: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteNote(String noteId) async {
    try {
      final attachments = await _localDataSource.getAttachmentsByNoteId(noteId);
      await _localDataSource.deleteNoteById(noteId);
      for (final att in attachments) {
        await _fileEncryptionService.deleteEncryptedFile(
          att.localEncryptedPath,
        );
      }
      return const Right(unit);
    } catch (e) {
      return Left(DatabaseFailure('فشل حذف المقالة: $e'));
    }
  }

  @override
  Stream<Either<Failure, List<AttachmentEntity>>> watchAttachments({
    String? noteId,
    String? taskId,
  }) {
    return _localDataSource
        .watchAttachments(noteId: noteId, taskId: taskId)
        .transform(
          StreamTransformer.fromHandlers(
            handleData: (records, sink) {
              sink.add(Right(records.map((r) => r.toEntity()).toList()));
            },
            handleError: (error, stackTrace, sink) {
              sink.add(Left(DatabaseFailure('فشل قراءة المرفقات: $error')));
            },
          ),
        );
  }

  @override
  Future<Either<Failure, AttachmentEntity>> attachEncryptedFile({
    required String attachmentId,
    required String sourcePath,
    required String originalName,
    String? noteId,
    String? taskId,
  }) async {
    try {
      final encrypted = await _fileEncryptionService.encryptFileFromPath(
        sourcePath: sourcePath,
        attachmentId: attachmentId,
      );

      final mimeType =
          lookupMimeType(originalName) ?? 'application/octet-stream';

      final attachment = AttachmentEntity(
        id: attachmentId,
        taskId: taskId,
        noteId: noteId,
        originalName: originalName,
        mimeType: mimeType,
        sizeBytes: encrypted.sizeBytes,
        localEncryptedPath: encrypted.encryptedPath,
        encryptionIv: encrypted.encryptionIvHex,
        sha256Hash: encrypted.sha256Hash,
        createdAt: DateTime.now(),
      );

      await _localDataSource.insertAttachment(attachment.toCompanion());
      return Right(attachment);
    } catch (e) {
      return Left(EncryptionFailure('فشل تشفير وإرفاق الملف: $e'));
    }
  }

  @override
  Future<Either<Failure, Uint8List>> decryptAttachment(
    AttachmentEntity attachment,
  ) async {
    try {
      final bytes = await _fileEncryptionService.decryptFileToMemory(
        attachment.localEncryptedPath,
      );
      return Right(bytes);
    } catch (e) {
      return Left(
        EncryptionFailure(
          'فشل فك تشفير الملف — قد يكون الملف تالفاً أو تم التلاعب به: $e',
        ),
      );
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteAttachment(
    AttachmentEntity attachment,
  ) async {
    try {
      await _localDataSource.deleteAttachmentById(attachment.id);
      await _fileEncryptionService.deleteEncryptedFile(
        attachment.localEncryptedPath,
      );
      return const Right(unit);
    } catch (e) {
      return Left(StorageFailure('فشل حذف المرفق: $e'));
    }
  }

  @override
  Future<Either<Failure, List<SearchResultEntity>>> searchAll(
    String query,
  ) async {
    try {
      final results = await _localDataSource.searchFts(query);
      return Right(results);
    } catch (e) {
      return Left(DatabaseFailure('فشل البحث الفوري: $e'));
    }
  }
}
