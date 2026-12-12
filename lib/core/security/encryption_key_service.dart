import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EncryptionKeyService {
  static const String _dbKeyStorageName = 'vault_task_db_master_key_v1';
  static const String _fileKeyStorageName = 'vault_task_file_master_key_v1';

  final FlutterSecureStorage _secureStorage;

  const EncryptionKeyService(this._secureStorage);

  Future<String> getOrCreateDatabaseKey() {
    return _getOrCreateHexKey(_dbKeyStorageName);
  }

  Future<Uint8List> getOrCreateFileKeyBytes() async {
    final hex = await _getOrCreateHexKey(_fileKeyStorageName);
    return _hexToBytes(hex);
  }

  Future<String> _getOrCreateHexKey(String storageName) async {
    final existingKey = await _secureStorage.read(key: storageName);
    if (existingKey != null && existingKey.length == 64) {
      return existingKey;
    }

    final newKey = _generateSecureHexKey(byteLength: 32);
    await _secureStorage.write(key: storageName, value: newKey);
    return newKey;
  }

  String _generateSecureHexKey({required int byteLength}) {
    final random = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  Uint8List _hexToBytes(String hex) {
    final result = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < result.length; i++) {
      result[i] = int.parse(hex.substring(i * 2, i * 2 + 2), radix: 16);
    }
    return result;
  }
}
