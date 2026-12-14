import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vault_task_app/core/security/backup_crypto_service.dart';

void main() {
  const service = BackupCryptoService();

  group('BackupCryptoService', () {
    test(
      'يحزم ويفك تشفير النسخة الاحتياطية مع الحفاظ على النص العربي',
      () async {
        const payload = '{"app":"VaultTask","note":"ملاحظة مشفّرة 123"}';
        const password = 'strong-password-2026';

        final packed = await service.packAndProtect(
          jsonPayload: payload,
          password: password,
        );
        final unpacked = await service.unpackAndVerify(
          archiveBytes: packed,
          password: password,
        );

        expect(unpacked, equals(payload));
      },
    );

    test('ينتج مخرجات مختلفة لنفس البيانات وكلمة المرور بفضل Salt و Nonce العشوائيين', () async {
      const payload = '{"tasks":[1,2,3]}';
      const password = 'same-password';

      final first = await service.packAndProtect(
        jsonPayload: payload,
        password: password,
      );
      final second = await service.packAndProtect(
        jsonPayload: payload,
        password: password,
      );

      expect(first, isNot(equals(second)));
    });

    test('يرفض كلمة مرور أقل من 4 أحرف', () async {
      expect(
        () => service.packAndProtect(jsonPayload: '{}', password: '123'),
        throwsA(isA<BackupCryptoException>()),
      );
    });

    test('يرفض فك التشفير عند إدخال كلمة مرور خاطئة', () async {
      final packed = await service.packAndProtect(
        jsonPayload: '{"ok":true}',
        password: 'correct-password',
      );

      expect(
        () => service.unpackAndVerify(
          archiveBytes: packed,
          password: 'wrong-password',
        ),
        throwsA(isA<BackupCryptoException>()),
      );
    });

    test('يكتشف التلاعب بمحتوى ملف .vault المشفّر (AES-GCM MAC)', () async {
      final packed = await service.packAndProtect(
        jsonPayload: '{"secret":"vault"}',
        password: 'vault-password',
      );
      final tampered = Uint8List.fromList(packed);
      tampered[tampered.length - 1] ^= 0xFF;

      expect(
        () => service.unpackAndVerify(
          archiveBytes: tampered,
          password: 'vault-password',
        ),
        throwsA(isA<BackupCryptoException>()),
      );
    });

    test('يرفض الملفات التالفة أو التي لا تبدأ بترويسة VTBK', () async {
      final invalidBytes = Uint8List.fromList(List<int>.filled(80, 0x41));

      expect(
        () => service.unpackAndVerify(
          archiveBytes: invalidBytes,
          password: 'password',
        ),
        throwsA(isA<BackupCryptoException>()),
      );
    });
  });
}
