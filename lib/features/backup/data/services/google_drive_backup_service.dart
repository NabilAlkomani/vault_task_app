import 'dart:async';
import 'dart:typed_data';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;

class DriveBackupMetadata {
  final String fileId;
  final DateTime? modifiedTime;
  final int sizeBytes;

  const DriveBackupMetadata({
    required this.fileId,
    required this.modifiedTime,
    required this.sizeBytes,
  });
}

class GoogleDriveBackupService {
  static const String _scope = drive.DriveApi.driveAppdataScope;
  static const String _backupFileName = 'vault_task_backup.vault';
  static const String _serverClientId =
      '32882160846-id77m5hgoqhbf5nuib3m3cvqutsn8844.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  bool _initialized = false;
  GoogleSignInAccount? _currentAccount;

  String? get currentUserEmail => _currentAccount?.email;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _googleSignIn.initialize(serverClientId: _serverClientId);
    _initialized = true;
  }

  Future<GoogleSignInAccount?> trySilentSignIn() async {
    try {
      await _ensureInitialized();
      final pending = _googleSignIn.attemptLightweightAuthentication();
      if (pending != null) {
        _currentAccount = await pending;
      }
      return _currentAccount;
    } catch (_) {
      return null;
    }
  }

  Future<GoogleSignInAccount> signIn() async {
    await _ensureInitialized();
    final account = await _googleSignIn.authenticate(scopeHint: const [_scope]);
    _currentAccount = account;
    return account;
  }

  Future<void> signOut() async {
    await _ensureInitialized();
    await _googleSignIn.signOut();
    _currentAccount = null;
  }

  Future<T> _withDriveApi<T>(
    Future<T> Function(drive.DriveApi api) action, {
    bool interactive = true,
  }) async {
    var account = _currentAccount;
    if (account == null) {
      if (!interactive) {
        throw StateError('حساب Google غير مرتبط');
      }
      account = await signIn();
    }

    var auth = await account.authorizationClient.authorizationForScopes(const [
      _scope,
    ]);
    if (auth == null) {
      if (!interactive) {
        throw StateError('يتطلب تفويض الوصول إلى Google Drive');
      }
      auth = await account.authorizationClient.authorizeScopes(const [_scope]);
    }

    final client = _BearerAuthClient(auth.accessToken);
    try {
      final api = drive.DriveApi(client);
      return await action(api);
    } finally {
      client.close();
    }
  }

  Future<DriveBackupMetadata?> getLatestBackupInfo({
    bool interactive = false,
  }) async {
    return _withDriveApi(
      (api) => _findExistingBackup(api),
      interactive: interactive,
    );
  }

  Future<DriveBackupMetadata> uploadBackup(Uint8List archiveBytes) async {
    return _withDriveApi((api) async {
      final existing = await _findExistingBackup(api);
      final media = drive.Media(
        Stream.value(archiveBytes),
        archiveBytes.length,
        contentType: 'application/octet-stream',
      );

      final drive.File result;
      if (existing != null) {
        final metadata = drive.File()..name = _backupFileName;
        result = await api.files.update(
          metadata,
          existing.fileId,
          uploadMedia: media,
          $fields: 'id, modifiedTime, size',
        );
      } else {
        final metadata = drive.File()
          ..name = _backupFileName
          ..parents = const ['appDataFolder'];
        result = await api.files.create(
          metadata,
          uploadMedia: media,
          $fields: 'id, modifiedTime, size',
        );
      }

      return DriveBackupMetadata(
        fileId: result.id ?? existing?.fileId ?? '',
        modifiedTime: result.modifiedTime?.toLocal() ?? DateTime.now(),
        sizeBytes: int.tryParse(result.size ?? '') ?? archiveBytes.length,
      );
    });
  }

  Future<Uint8List> downloadBackup() async {
    return _withDriveApi((api) async {
      final existing = await _findExistingBackup(api);
      if (existing == null) {
        throw StateError('لا توجد نسخة احتياطية محفوظة على Google Drive بعد');
      }

      final response = await api.files.get(
        existing.fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );

      if (response is! drive.Media) {
        throw StateError('تعذّر تحميل ملف النسخة من Google Drive');
      }

      final builder = BytesBuilder(copy: false);
      await for (final chunk in response.stream) {
        builder.add(chunk);
      }
      return builder.toBytes();
    });
  }

  Future<DriveBackupMetadata?> _findExistingBackup(drive.DriveApi api) async {
    final list = await api.files.list(
      spaces: 'appDataFolder',
      q: "name = '$_backupFileName' and trashed = false",
      $fields: 'files(id, name, modifiedTime, size)',
      pageSize: 1,
    );

    final files = list.files;
    if (files == null || files.isEmpty || files.first.id == null) return null;

    final file = files.first;
    return DriveBackupMetadata(
      fileId: file.id!,
      modifiedTime: file.modifiedTime?.toLocal(),
      sizeBytes: int.tryParse(file.size ?? '') ?? 0,
    );
  }
}

class _BearerAuthClient extends http.BaseClient {
  final String _accessToken;
  final http.Client _inner = http.Client();

  _BearerAuthClient(this._accessToken);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers['Authorization'] = 'Bearer $_accessToken';
    return _inner.send(request);
  }

  @override
  void close() {
    _inner.close();
  }
}
