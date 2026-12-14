import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppLockService extends ChangeNotifier {
  static const _pinHashStorageKey = 'vault_task_app_lock_pin_v1';
  static const _lockEnabledKey = 'app_lock_enabled';
  static const _biometricEnabledKey = 'app_lock_biometric_enabled';
  static const _autoLockSecondsKey = 'app_lock_timeout_seconds';

  static const int _saltLength = 16;
  static const int _pbkdf2Iterations = 50000;

  final FlutterSecureStorage _secureStorage;
  final SharedPreferences _prefs;
  final LocalAuthentication _localAuth;

  bool _isEnabled = false;
  bool _isBiometricEnabled = false;
  int _autoLockSeconds = 60;
  bool _isLocked = false;
  bool _isAuthenticating = false;
  DateTime? _pausedAt;

  AppLockService(
    this._secureStorage,
    this._prefs, [
    LocalAuthentication? localAuth,
  ]) : _localAuth = localAuth ?? LocalAuthentication();

  bool get isEnabled => _isEnabled;
  bool get isBiometricEnabled => _isBiometricEnabled;
  int get autoLockSeconds => _autoLockSeconds;
  bool get isLocked => _isLocked;

  Future<void> init() async {
    final storedHash = await _secureStorage.read(key: _pinHashStorageKey);
    final prefEnabled = _prefs.getBool(_lockEnabledKey) ?? false;

    _isEnabled = prefEnabled && storedHash != null && storedHash.isNotEmpty;
    _isBiometricEnabled =
        _isEnabled && (_prefs.getBool(_biometricEnabledKey) ?? false);
    _autoLockSeconds = _prefs.getInt(_autoLockSecondsKey) ?? 60;
    _isLocked = _isEnabled;
  }

  Future<bool> isBiometricAvailable() async {
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      if (!supported || !canCheck) return false;

      final available = await _localAuth.getAvailableBiometrics();
      return available.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics({
    String reason = 'استخدم البصمة لفتح VaultTask',
    bool unlockOnSuccess = true,
  }) async {
    if (_isAuthenticating) return false;
    _isAuthenticating = true;

    try {
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (didAuthenticate && unlockOnSuccess) {
        _isLocked = false;
        _pausedAt = null;
        notifyListeners();
      }
      return didAuthenticate;
    } catch (_) {
      return false;
    } finally {
      _isAuthenticating = false;
    }
  }

  Future<void> setPin(String pin) async {
    final trimmed = pin.trim();
    if (trimmed.length < 4 || trimmed.length > 6) {
      throw ArgumentError('يجب أن يتكون رمز المرور من 4 إلى 6 أرقام');
    }

    final encodedHash = await _deriveStoredHash(trimmed);
    await _secureStorage.write(key: _pinHashStorageKey, value: encodedHash);
    await _prefs.setBool(_lockEnabledKey, true);

    _isEnabled = true;
    _isLocked = false;
    notifyListeners();
  }

  Future<bool> verifyPin(String pin, {bool unlockOnSuccess = true}) async {
    final stored = await _secureStorage.read(key: _pinHashStorageKey);
    if (stored == null || !stored.contains(':')) return false;

    final parts = stored.split(':');
    if (parts.length != 2) return false;

    final salt = base64Decode(parts[0]);
    final expectedHash = base64Decode(parts[1]);
    final candidateHash = await _deriveHashBytes(pin.trim(), salt);

    final matched = _constantTimeEquals(expectedHash, candidateHash);
    if (matched && unlockOnSuccess) {
      _isLocked = false;
      _pausedAt = null;
      notifyListeners();
    }
    return matched;
  }

  Future<void> disableLock() async {
    await _secureStorage.delete(key: _pinHashStorageKey);
    await _prefs.setBool(_lockEnabledKey, false);
    await _prefs.setBool(_biometricEnabledKey, false);

    _isEnabled = false;
    _isBiometricEnabled = false;
    _isLocked = false;
    _pausedAt = null;
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (!_isEnabled && enabled) return;
    _isBiometricEnabled = enabled;
    await _prefs.setBool(_biometricEnabledKey, enabled);
    notifyListeners();
  }

  Future<void> setAutoLockSeconds(int seconds) async {
    _autoLockSeconds = seconds;
    await _prefs.setInt(_autoLockSecondsKey, seconds);
    notifyListeners();
  }

  void lockNow() {
    if (!_isEnabled || _isLocked) return;
    _isLocked = true;
    notifyListeners();
  }

  void handleAppPaused() {
    if (!_isEnabled || _isLocked || _isAuthenticating) return;
    _pausedAt ??= DateTime.now();
  }

  void handleAppResumed() {
    if (!_isEnabled || _isLocked || _isAuthenticating) return;
    final pausedAt = _pausedAt;
    _pausedAt = null;
    if (pausedAt == null) return;

    final elapsedSeconds = DateTime.now().difference(pausedAt).inSeconds;
    if (elapsedSeconds >= _autoLockSeconds) {
      _isLocked = true;
      notifyListeners();
    }
  }

  Future<String> _deriveStoredHash(String pin) async {
    final random = Random.secure();
    final salt = List<int>.generate(_saltLength, (_) => random.nextInt(256));
    final hashBytes = await _deriveHashBytes(pin, salt);
    return '${base64Encode(salt)}:${base64Encode(hashBytes)}';
  }

  Future<List<int>> _deriveHashBytes(String pin, List<int> salt) {
    final saltCopy = List<int>.from(salt);
    return Isolate.run(() async {
      final pbkdf2 = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: _pbkdf2Iterations,
        bits: 256,
      );
      final key = await pbkdf2.deriveKeyFromPassword(
        password: pin,
        nonce: saltCopy,
      );
      return key.extractBytes();
    });
  }

  bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
