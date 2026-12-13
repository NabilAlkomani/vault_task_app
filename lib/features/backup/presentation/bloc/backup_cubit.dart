import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vault_task_app/core/security/backup_crypto_service.dart';
import 'package:vault_task_app/features/backup/data/services/google_drive_backup_service.dart';
import 'package:vault_task_app/features/backup/data/services/local_backup_service.dart';

class BackupState extends Equatable {
  final bool isBusy;
  final String? busyLabel;
  final String? driveEmail;
  final DateTime? lastLocalBackupAt;
  final DateTime? lastDriveBackupAt;
  final int? driveBackupSizeBytes;
  final String? successMessage;
  final String? errorMessage;

  const BackupState({
    this.isBusy = false,
    this.busyLabel,
    this.driveEmail,
    this.lastLocalBackupAt,
    this.lastDriveBackupAt,
    this.driveBackupSizeBytes,
    this.successMessage,
    this.errorMessage,
  });

  BackupState copyWith({
    bool? isBusy,
    String? busyLabel,
    bool clearBusyLabel = false,
    String? driveEmail,
    bool clearDriveEmail = false,
    DateTime? lastLocalBackupAt,
    DateTime? lastDriveBackupAt,
    bool clearDriveBackupMeta = false,
    int? driveBackupSizeBytes,
    String? successMessage,
    String? errorMessage,
    bool clearMessages = false,
  }) {
    return BackupState(
      isBusy: isBusy ?? this.isBusy,
      busyLabel: clearBusyLabel ? null : (busyLabel ?? this.busyLabel),
      driveEmail: clearDriveEmail ? null : (driveEmail ?? this.driveEmail),
      lastLocalBackupAt: lastLocalBackupAt ?? this.lastLocalBackupAt,
      lastDriveBackupAt: clearDriveBackupMeta
          ? null
          : (lastDriveBackupAt ?? this.lastDriveBackupAt),
      driveBackupSizeBytes: clearDriveBackupMeta
          ? null
          : (driveBackupSizeBytes ?? this.driveBackupSizeBytes),
      successMessage: clearMessages
          ? null
          : (successMessage ?? this.successMessage),
      errorMessage: clearMessages ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    isBusy,
    busyLabel,
    driveEmail,
    lastLocalBackupAt,
    lastDriveBackupAt,
    driveBackupSizeBytes,
    successMessage,
    errorMessage,
  ];
}

class BackupCubit extends Cubit<BackupState> {
  final LocalBackupService _localBackup;
  final GoogleDriveBackupService _driveBackup;

  BackupCubit({
    required LocalBackupService localBackup,
    required this._driveBackup,
  }) : _localBackup = localBackup,
       super(
         BackupState(
           lastLocalBackupAt: localBackup.lastLocalBackupAt,
           lastDriveBackupAt: localBackup.lastDriveBackupAt,
         ),
       );

  Future<void> init() async {
    final account = await _driveBackup.trySilentSignIn();
    if (isClosed) return;

    if (account == null) return;
    emit(state.copyWith(driveEmail: account.email));

    try {
      final info = await _driveBackup.getLatestBackupInfo(interactive: false);
      if (isClosed || info == null) return;
      emit(
        state.copyWith(
          lastDriveBackupAt: info.modifiedTime,
          driveBackupSizeBytes: info.sizeBytes,
        ),
      );
    } catch (_) {}
  }

  Future<void> exportAndShare(String password) async {
    emit(
      state.copyWith(
        isBusy: true,
        busyLabel: 'جاري تجهيز ملف النسخة الاحتياطية...',
        clearMessages: true,
      ),
    );

    try {
      final file = await _localBackup.exportToShareableFile(password: password);
      if (isClosed) return;

      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          lastLocalBackupAt: _localBackup.lastLocalBackupAt,
        ),
      );

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'نسخة VaultTask الاحتياطية',
          text: 'ملف النسخة الاحتياطية لتطبيق VaultTask',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  Future<void> restoreFromLocalFile({
    required String filePath,
    required String password,
  }) async {
    emit(
      state.copyWith(
        isBusy: true,
        busyLabel: 'جاري التحقق واستعادة البيانات...',
        clearMessages: true,
      ),
    );

    try {
      final bytes = await File(filePath).readAsBytes();
      final summary = await _localBackup.restoreFromBytes(
        archiveBytes: bytes,
        password: password,
      );
      if (isClosed) return;

      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          successMessage:
              'تمت الاستعادة بنجاح (${summary.tasksCount} مهمة، ${summary.projectsCount} مشروع، ${summary.notesCount} مقالة، ${summary.attachmentsCount} مرفق)',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  Future<void> connectGoogleDrive() async {
    emit(
      state.copyWith(
        isBusy: true,
        busyLabel: 'جاري ربط حساب Google...',
        clearMessages: true,
      ),
    );

    try {
      final account = await _driveBackup.signIn();
      final info = await _driveBackup.getLatestBackupInfo(interactive: true);
      if (isClosed) return;

      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          driveEmail: account.email,
          lastDriveBackupAt: info?.modifiedTime,
          driveBackupSizeBytes: info?.sizeBytes,
          successMessage: 'تم ربط حساب ${account.email} بنجاح',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  Future<void> disconnectGoogleDrive() async {
    await _driveBackup.signOut();
    if (isClosed) return;
    emit(
      state.copyWith(
        clearDriveEmail: true,
        clearDriveBackupMeta: true,
        successMessage: 'تم فصل حساب Google Drive',
      ),
    );
  }

  Future<void> backupToGoogleDrive(String password) async {
    emit(
      state.copyWith(
        isBusy: true,
        busyLabel: 'جاري تجهيز ورفع النسخة إلى Google Drive...',
        clearMessages: true,
      ),
    );

    try {
      final bytes = await _localBackup.buildBackupBytes(password: password);
      final meta = await _driveBackup.uploadBackup(bytes);
      await _localBackup.markDriveBackupNow();
      if (isClosed) return;

      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          driveEmail: _driveBackup.currentUserEmail,
          lastDriveBackupAt: meta.modifiedTime ?? DateTime.now(),
          driveBackupSizeBytes: meta.sizeBytes,
          successMessage: 'تم حفظ النسخة الاحتياطية على Google Drive بنجاح',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  Future<void> restoreFromGoogleDrive(String password) async {
    emit(
      state.copyWith(
        isBusy: true,
        busyLabel: 'جاري تحميل واستعادة النسخة من Google Drive...',
        clearMessages: true,
      ),
    );

    try {
      final bytes = await _driveBackup.downloadBackup();
      final summary = await _localBackup.restoreFromBytes(
        archiveBytes: bytes,
        password: password,
      );
      if (isClosed) return;

      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          driveEmail: _driveBackup.currentUserEmail,
          successMessage:
              'تمت الاستعادة من Google Drive (${summary.tasksCount} مهمة، ${summary.projectsCount} مشروع، ${summary.notesCount} مقالة)',
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isBusy: false,
          clearBusyLabel: true,
          errorMessage: _friendlyError(e),
        ),
      );
    }
  }

  void clearMessages() {
    emit(state.copyWith(clearMessages: true));
  }

  String _friendlyError(Object e) {
    if (e is BackupCryptoException) return e.message;
    if (e is StateError) return e.message;
    final text = e.toString();
    if (text.contains('canceled') || text.contains('cancelled')) {
      return 'تم إلغاء العملية';
    }
    if (text.contains('ApiException: 10') ||
        text.contains('DEVELOPER_ERROR') ||
        text.contains('unknownError')) {
      return 'تعذّر تسجيل الدخول بـ Google — تأكد من إضافة بصمة SHA-1 وتفعيل Google Drive API في Google Cloud Console';
    }
    return 'حدث خطأ: $text';
  }
}
