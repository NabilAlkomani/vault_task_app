import 'package:equatable/equatable.dart';

class NoteEntity extends Equatable {
  final String id;
  final String? projectId;
  final String title;
  final String contentJson;
  final String plainText;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;

  const NoteEntity({
    required this.id,
    this.projectId,
    required this.title,
    required this.contentJson,
    required this.plainText,
    this.isPinned = false,
    required this.createdAt,
    required this.updatedAt,
  });

  NoteEntity copyWith({
    String? projectId,
    bool clearProjectId = false,
    String? title,
    String? contentJson,
    String? plainText,
    bool? isPinned,
    DateTime? updatedAt,
  }) {
    return NoteEntity(
      id: id,
      projectId: clearProjectId ? null : (projectId ?? this.projectId),
      title: title ?? this.title,
      contentJson: contentJson ?? this.contentJson,
      plainText: plainText ?? this.plainText,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    projectId,
    title,
    contentJson,
    plainText,
    isPinned,
    createdAt,
    updatedAt,
  ];
}
