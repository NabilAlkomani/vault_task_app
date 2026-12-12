import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EncryptionKeyService {
  static const String _dbKeyStorageName = 'vault_task_db_master_key_v1';

  final FlutterSecureStorage _secureStorage;

  const EncryptionKeyService(this._secureStorage);

  Future<String> getOrCreateDatabaseKey() async {
    final existingKey = await _secureStorage.read(key: _dbKeyStorageName);
    if (existingKey != null && existingKey.length == 64) {
      return existingKey;
    }

    final newKey = _generateSecureHexKey(byteLength: 32);
    await _secureStorage.write(key: _dbKeyStorageName, value: newKey);
    return newKey;
  }

  String _generateSecureHexKey({required int byteLength}) {
    final random = Random.secure();
    final bytes = List<int>.generate(byteLength, (_) => random.nextInt(256));
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}
