import 'package:equatable/equatable.dart';

enum SearchEntityType {
  task('task'),
  note('note');

  final String value;
  const SearchEntityType(this.value);

  static SearchEntityType fromString(String value) {
    return value == 'note' ? SearchEntityType.note : SearchEntityType.task;
  }
}

class SearchResultEntity extends Equatable {
  final String entityId;
  final SearchEntityType type;
  final String title;
  final String bodyPreview;

  const SearchResultEntity({
    required this.entityId,
    required this.type,
    required this.title,
    required this.bodyPreview,
  });

  @override
  List<Object> get props => [entityId, type, title, bodyPreview];
}
