import 'dart:async';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';
import 'package:vault_task_app/core/error/failures.dart';
import 'package:vault_task_app/features/vault/domain/entities/attachment_entity.dart';
import 'package:vault_task_app/features/vault/domain/usecases/attachment_usecases.dart';

class AttachmentsState extends Equatable {
  final List<AttachmentEntity> attachments;
  final bool isLoading;
  final bool isEncrypting;
  final String? errorMessage;

  const AttachmentsState({
    this.attachments = const [],
    this.isLoading = false,
    this.isEncrypting = false,
    this.errorMessage,
  });

  AttachmentsState copyWith({
    List<AttachmentEntity>? attachments,
    bool? isLoading,
    bool? isEncrypting,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AttachmentsState(
      attachments: attachments ?? this.attachments,
      isLoading: isLoading ?? this.isLoading,
      isEncrypting: isEncrypting ?? this.isEncrypting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    attachments,
    isLoading,
    isEncrypting,
    errorMessage,
  ];
}

class AttachmentsCubit extends Cubit<AttachmentsState> {
  final WatchAttachmentsUseCase _watchAttachments;
  final AttachEncryptedFileUseCase _attachEncryptedFile;
  final DecryptAttachmentUseCase _decryptAttachment;
  final DeleteAttachmentUseCase _deleteAttachment;

  StreamSubscription<Either<Failure, List<AttachmentEntity>>>? _subscription;

  AttachmentsCubit({
    required this._watchAttachments,
    required this._attachEncryptedFile,
    required this._decryptAttachment,
    required this._deleteAttachment,
  }) : super(const AttachmentsState());

  void watch({String? noteId, String? taskId}) {
    _subscription?.cancel();
    if (noteId == null && taskId == null) {
      emit(const AttachmentsState());
      return;
    }

    emit(state.copyWith(isLoading: true, clearError: true));
    _subscription = _watchAttachments(noteId: noteId, taskId: taskId).listen((
      result,
    ) {
      if (isClosed) return;
      result.fold(
        (failure) => emit(
          state.copyWith(isLoading: false, errorMessage: failure.message),
        ),
        (items) => emit(
          state.copyWith(
            isLoading: false,
            attachments: items,
            clearError: true,
          ),
        ),
      );
    });
  }

  Future<bool> attachFile({
    required String sourcePath,
    required String originalName,
    String? noteId,
    String? taskId,
  }) async {
    emit(state.copyWith(isEncrypting: true, clearError: true));

    final result = await _attachEncryptedFile(
      AttachEncryptedFileParams(
        sourcePath: sourcePath,
        originalName: originalName,
        noteId: noteId,
        taskId: taskId,
      ),
    );

    if (isClosed) return false;

    return result.fold(
      (failure) {
        emit(
          state.copyWith(isEncrypting: false, errorMessage: failure.message),
        );
        return false;
      },
      (_) {
        emit(state.copyWith(isEncrypting: false, clearError: true));
        return true;
      },
    );
  }

  Future<Either<Failure, Uint8List>> decryptFile(AttachmentEntity attachment) {
    return _decryptAttachment(attachment);
  }

  Future<void> removeAttachment(AttachmentEntity attachment) async {
    final result = await _deleteAttachment(attachment);
    if (isClosed) return;
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(clearError: true)),
    );
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
