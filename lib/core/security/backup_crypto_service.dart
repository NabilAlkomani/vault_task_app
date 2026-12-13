import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class BackupCryptoException implements Exception {
  final String message;
  const BackupCryptoException(this.message);

  @override
  String toString() => message;
}

class BackupCryptoService {
  static const List<int> _magicBytes = [0x56, 0x54, 0x42, 0x4B]; // "VTBK"
  static const int _formatVersion = 1;
  static const int _saltLength = 16;
  static const int _pbkdf2Iterations = 100000;

  const BackupCryptoService();

  /// يضغط محتوى النسخة (JSON) ويحميه بكلمة مرور داخل Isolate منفصل
  Future<Uint8List> packAndProtect({
    required String jsonPayload,
    required String password,
  }) async {
    if (password.length < 4) {
      throw const BackupCryptoException(
        'يجب أن تتكون كلمة مرور النسخة الاحتياطية من 4 أحرف على الأقل',
      );
    }

    return Isolate.run(() async {
      final rawBytes = utf8.encode(jsonPayload);
      final compressed = gzip.encode(rawBytes);

      final random = Random.secure();
      final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: _pbkdf2Iterations,
        bits: 256,
      );
      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );

      final aesGcm = AesGcm.with256bits();
      final nonce = aesGcm.newNonce();
      final secretBox = await aesGcm.encrypt(
        compressed,
        secretKey: secretKey,
        nonce: nonce,
      );

      final builder = BytesBuilder(copy: false)
        ..add(_magicBytes)
        ..addByte(_formatVersion)
        ..add(salt)
        ..add(secretBox.concatenation());

      return builder.toBytes();
    });
  }

  /// يتحقق من سلامة ملف .vault ويفك حمايته وضغطه داخل Isolate منفصل
  Future<String> unpackAndVerify({
    required Uint8List archiveBytes,
    required String password,
  }) async {
    return Isolate.run(() async {
      final aesGcm = AesGcm.with256bits();
      final headerLength = _magicBytes.length + 1 + _saltLength;
      final minLength =
          headerLength + aesGcm.nonceLength + aesGcm.macAlgorithm.macLength;

      if (archiveBytes.length < minLength) {
        throw const BackupCryptoException(
          'ملف النسخة الاحتياطية غير صالح أو تالف',
        );
      }

      for (var i = 0; i < _magicBytes.length; i++) {
        if (archiveBytes[i] != _magicBytes[i]) {
          throw const BackupCryptoException(
            'هذا الملف ليس نسخة احتياطية صالحة لـ VaultTask',
          );
        }
      }

      final version = archiveBytes[_magicBytes.length];
      if (version != _formatVersion) {
        throw const BackupCryptoException(
          'إصدار ملف النسخة الاحتياطية غير مدعوم',
        );
      }

      final saltStart = _magicBytes.length + 1;
      final saltEnd = saltStart + _saltLength;
      final salt = archiveBytes.sublist(saltStart, saltEnd);
      final encryptedPayload = archiveBytes.sublist(saltEnd);

      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: _pbkdf2Iterations,
        bits: 256,
      );
      final secretKey = await pbkdf2.deriveKeyFromPassword(
        password: password,
        nonce: salt,
      );

      try {
        final secretBox = SecretBox.fromConcatenation(
          encryptedPayload,
          nonceLength: aesGcm.nonceLength,
          macLength: aesGcm.macAlgorithm.macLength,
        );
        final compressed = await aesGcm.decrypt(
          secretBox,
          secretKey: secretKey,
        );
        final rawBytes = gzip.decode(compressed);
        return utf8.decode(rawBytes);
      } on SecretBoxAuthenticationError {
        throw const BackupCryptoException(
          'كلمة المرور غير صحيحة أو تم التلاعب بالملف',
        );
      } catch (_) {
        throw const BackupCryptoException('تعذّر قراءة ملف النسخة الاحتياطية');
      }
    });
  }
}
