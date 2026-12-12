import 'package:equatable/equatable.dart';

class AttachmentEntity extends Equatable {
  final String id;
  final String? taskId;
  final String? noteId;
  final String originalName;
  final String mimeType;
  final int sizeBytes;
  final String localEncryptedPath;
  final String? thumbnailEncryptedPath;
  final String encryptionIv;
  final String sha256Hash;
  final DateTime createdAt;

  const AttachmentEntity({
    required this.id,
    this.taskId,
    this.noteId,
    required this.originalName,
    required this.mimeType,
    required this.sizeBytes,
    required this.localEncryptedPath,
    this.thumbnailEncryptedPath,
    required this.encryptionIv,
    required this.sha256Hash,
    required this.createdAt,
  });

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf => mimeType == 'application/pdf';

  @override
  List<Object?> get props => [
    id,
    taskId,
    noteId,
    originalName,
    mimeType,
    sizeBytes,
    localEncryptedPath,
    thumbnailEncryptedPath,
    encryptionIv,
    sha256Hash,
    createdAt,
  ];
}
