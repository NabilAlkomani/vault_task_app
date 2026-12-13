import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto_hash;
import 'package:cryptography/cryptography.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class EncryptedFileResult {
  final String encryptedPath;
  final String encryptionIvHex;
  final String sha256Hash;
  final int sizeBytes;

  const EncryptedFileResult({
    required this.encryptedPath,
    required this.encryptionIvHex,
    required this.sha256Hash,
    required this.sizeBytes,
  });
}

class FileEncryptionService {
  final Uint8List _masterKeyBytes;

  const FileEncryptionService(this._masterKeyBytes);

  Future<Directory> _getVaultDirectory() async {
    final docsDir = await getApplicationDocumentsDirectory();
    final vaultDir = Directory(p.join(docsDir.path, 'vault_files'));
    if (!await vaultDir.exists()) {
      await vaultDir.create(recursive: true);
    }
    return vaultDir;
  }

  Future<EncryptedFileResult> encryptFileFromPath({
    required String sourcePath,
    required String attachmentId,
  }) async {
    final vaultDir = await _getVaultDirectory();
    final destPath = p.join(vaultDir.path, '$attachmentId.enc');
    final keyCopy = Uint8List.fromList(_masterKeyBytes);

    return Isolate.run(() async {
      final sourceFile = File(sourcePath);
      final plainBytes = await sourceFile.readAsBytes();
      final digest = crypto_hash.sha256.convert(plainBytes).toString();

      final algorithm = AesGcm.with256bits();
      final secretKey = SecretKey(keyCopy);
      final nonce = algorithm.newNonce();

      final secretBox = await algorithm.encrypt(
        plainBytes,
        secretKey: secretKey,
        nonce: nonce,
      );

      final combined = secretBox.concatenation();
      await File(destPath).writeAsBytes(combined, flush: true);

      final ivHex = nonce
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();

      return EncryptedFileResult(
        encryptedPath: destPath,
        encryptionIvHex: ivHex,
        sha256Hash: digest,
        sizeBytes: plainBytes.length,
      );
    });
  }

  Future<Uint8List> decryptFileToMemory(String encryptedPath) async {
    final keyCopy = Uint8List.fromList(_masterKeyBytes);

    return Isolate.run(() async {
      final file = File(encryptedPath);
      if (!await file.exists()) {
        throw const FileSystemException('الملف المشفر غير موجود على الجهاز');
      }

      final encryptedBytes = await file.readAsBytes();
      final algorithm = AesGcm.with256bits();
      final secretBox = SecretBox.fromConcatenation(
        encryptedBytes,
        nonceLength: algorithm.nonceLength,
        macLength: algorithm.macAlgorithm.macLength,
      );

      final plainBytes = await algorithm.decrypt(
        secretBox,
        secretKey: SecretKey(keyCopy),
      );
      return Uint8List.fromList(plainBytes);
    });
  }

  Future<void> deleteEncryptedFile(String encryptedPath) async {
    final file = File(encryptedPath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<EncryptedFileResult> encryptBytes({
    required Uint8List plainBytes,
    required String attachmentId,
  }) async {
    final vaultDir = await _getVaultDirectory();
    final destPath = p.join(vaultDir.path, '$attachmentId.enc');
    final keyCopy = Uint8List.fromList(_masterKeyBytes);
    final bytesCopy = Uint8List.fromList(plainBytes);

    return Isolate.run(() async {
      final digest = crypto_hash.sha256.convert(bytesCopy).toString();

      final algorithm = AesGcm.with256bits();
      final secretKey = SecretKey(keyCopy);
      final nonce = algorithm.newNonce();

      final secretBox = await algorithm.encrypt(
        bytesCopy,
        secretKey: secretKey,
        nonce: nonce,
      );

      await File(destPath).writeAsBytes(secretBox.concatenation(), flush: true);

      final ivHex = nonce
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();

      return EncryptedFileResult(
        encryptedPath: destPath,
        encryptionIvHex: ivHex,
        sha256Hash: digest,
        sizeBytes: bytesCopy.length,
      );
    });
  }

  Future<void> deleteFilesNotIn(Set<String> activePaths) async {
    final vaultDir = await _getVaultDirectory();
    if (!await vaultDir.exists()) return;

    await for (final entity in vaultDir.list()) {
      if (entity is File && !activePaths.contains(entity.path)) {
        try {
          await entity.delete();
        } catch (_) {}
      }
    }
  }
}
