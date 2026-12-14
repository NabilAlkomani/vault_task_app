import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vault_task_app/core/security/backup_crypto_service.dart';
import 'package:vault_task_app/features/backup/data/services/google_drive_backup_service.dart';
import 'package:vault_task_app/features/backup/data/services/local_backup_service.dart';
import 'package:vault_task_app/features/backup/presentation/bloc/backup_cubit.dart';

class _MockLocalBackupService extends Mock implements LocalBackupService {}

class _MockGoogleDriveBackupService extends Mock
    implements GoogleDriveBackupService {}

class _MockGoogleSignInAccount extends Mock implements GoogleSignInAccount {}

void main() {
  late _MockLocalBackupService localBackup;
  late _MockGoogleDriveBackupService driveBackup;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    localBackup = _MockLocalBackupService();
    driveBackup = _MockGoogleDriveBackupService();

    when(() => localBackup.lastLocalBackupAt).thenReturn(null);
    when(() => localBackup.lastDriveBackupAt).thenReturn(null);
    when(() => localBackup.markDriveBackupNow()).thenAnswer((_) async {});
    when(() => driveBackup.currentUserEmail).thenReturn('nabil@example.com');
    when(() => driveBackup.signOut()).thenAnswer((_) async {});
  });

  group('BackupCubit', () {
    final backupDate = DateTime(2026, 12, 14, 17, 0);

    blocTest<BackupCubit, BackupState>(
      'connectGoogleDrive يربط الحساب ويعرض البريد وبيانات آخر نسخة',
      setUp: () {
        final account = _MockGoogleSignInAccount();
        when(() => account.email).thenReturn('nabil@example.com');
        when(() => driveBackup.signIn()).thenAnswer((_) async => account);
        when(() => driveBackup.getLatestBackupInfo(interactive: true))
            .thenAnswer(
              (_) async => DriveBackupMetadata(
                fileId: 'file-1',
                modifiedTime: backupDate,
                sizeBytes: 4096,
              ),
            );
      },
      build: () =>
          BackupCubit(localBackup: localBackup, driveBackup: driveBackup),
      act: (cubit) => cubit.connectGoogleDrive(),
      expect: () => [
        isA<BackupState>().having((s) => s.isBusy, 'isBusy', true),
        isA<BackupState>()
            .having((s) => s.isBusy, 'isBusy', false)
            .having((s) => s.driveEmail, 'driveEmail', 'nabil@example.com')
            .having((s) => s.driveBackupSizeBytes, 'sizeBytes', 4096)
            .having(
              (s) => s.successMessage,
              'successMessage',
              contains('nabil@example.com'),
            ),
      ],
    );

    blocTest<BackupCubit, BackupState>(
      'backupToGoogleDrive يبني النسخة ويرفعها ويسجل نجاح العملية',
      setUp: () {
        final fakeBytes = Uint8List.fromList([1, 2, 3, 4]);
        when(() => localBackup.buildBackupBytes(password: 'pass1234'))
            .thenAnswer((_) async => fakeBytes);
        when(() => driveBackup.uploadBackup(fakeBytes)).thenAnswer(
          (_) async => DriveBackupMetadata(
            fileId: 'file-2',
            modifiedTime: backupDate,
            sizeBytes: fakeBytes.length,
          ),
        );
      },
      build: () =>
          BackupCubit(localBackup: localBackup, driveBackup: driveBackup),
      act: (cubit) => cubit.backupToGoogleDrive('pass1234'),
      expect: () => [
        isA<BackupState>().having((s) => s.isBusy, 'isBusy', true),
        isA<BackupState>()
            .having((s) => s.isBusy, 'isBusy', false)
            .having((s) => s.lastDriveBackupAt, 'lastDriveBackupAt', backupDate)
            .having((s) => s.errorMessage, 'errorMessage', isNull)
            .having((s) => s.successMessage, 'successMessage', isNotNull),
      ],
      verify: (_) {
        verify(() => localBackup.markDriveBackupNow()).called(1);
      },
    );

    blocTest<BackupCubit, BackupState>(
      'restoreFromGoogleDrive يعرض رسالة خطأ واضحة عند كلمة مرور خاطئة',
      setUp: () {
        final fakeBytes = Uint8List.fromList([9, 8, 7]);
        when(() => driveBackup.downloadBackup())
            .thenAnswer((_) async => fakeBytes);
        when(
          () => localBackup.restoreFromBytes(
            archiveBytes: fakeBytes,
            password: 'wrong',
          ),
        ).thenThrow(
          const BackupCryptoException(
            'كلمة المرور غير صحيحة أو تم التلاعب بالملف',
          ),
        );
      },
      build: () =>
          BackupCubit(localBackup: localBackup, driveBackup: driveBackup),
      act: (cubit) => cubit.restoreFromGoogleDrive('wrong'),
      expect: () => [
        isA<BackupState>().having((s) => s.isBusy, 'isBusy', true),
        isA<BackupState>()
            .having((s) => s.isBusy, 'isBusy', false)
            .having(
              (s) => s.errorMessage,
              'errorMessage',
              'كلمة المرور غير صحيحة أو تم التلاعب بالملف',
            ),
      ],
    );

    blocTest<BackupCubit, BackupState>(
      'restoreFromGoogleDrive يعرض ملخص البيانات المستعادة عند النجاح',
      setUp: () {
        final fakeBytes = Uint8List.fromList([5, 6, 7]);
        when(() => driveBackup.downloadBackup())
            .thenAnswer((_) async => fakeBytes);
        when(
          () => localBackup.restoreFromBytes(
            archiveBytes: fakeBytes,
            password: 'valid',
          ),
        ).thenAnswer(
          (_) async => const BackupSummary(
            projectsCount: 2,
            tasksCount: 7,
            notesCount: 3,
            attachmentsCount: 1,
          ),
        );
      },
      build: () =>
          BackupCubit(localBackup: localBackup, driveBackup: driveBackup),
      act: (cubit) => cubit.restoreFromGoogleDrive('valid'),
      expect: () => [
        isA<BackupState>().having((s) => s.isBusy, 'isBusy', true),
        isA<BackupState>()
            .having((s) => s.isBusy, 'isBusy', false)
            .having(
              (s) => s.successMessage,
              'successMessage',
              contains('7 مهمة'),
            ),
      ],
    );
  });
}
