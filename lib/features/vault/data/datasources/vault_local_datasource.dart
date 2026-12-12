import 'package:drift/drift.dart';
import 'package:vault_task_app/core/database/app_database.dart';
import 'package:vault_task_app/features/vault/domain/entities/search_result_entity.dart';

abstract interface class VaultLocalDataSource {
  Stream<List<NoteRecord>> watchAllNotes();
  Future<void> upsertNote(NotesCompanion note);
  Future<void> updateNotePinned(String noteId, bool isPinned);
  Future<List<AttachmentRecord>> getAttachmentsByNoteId(String noteId);
  Future<void> deleteNoteById(String noteId);

  Stream<List<AttachmentRecord>> watchAttachments({
    String? noteId,
    String? taskId,
  });
  Future<void> insertAttachment(AttachmentsCompanion attachment);
  Future<void> deleteAttachmentById(String attachmentId);

  Future<List<SearchResultEntity>> searchFts(String rawQuery);
}

class VaultLocalDataSourceImpl implements VaultLocalDataSource {
  final AppDatabase _db;

  const VaultLocalDataSourceImpl(this._db);

  @override
  Stream<List<NoteRecord>> watchAllNotes() {
    return (_db.select(_db.notes)..orderBy([
          (n) => OrderingTerm(expression: n.isPinned, mode: OrderingMode.desc),
          (n) => OrderingTerm(expression: n.updatedAt, mode: OrderingMode.desc),
        ]))
        .watch();
  }

  @override
  Future<void> upsertNote(NotesCompanion note) async {
    await _db.into(_db.notes).insertOnConflictUpdate(note);
  }

  @override
  Future<void> updateNotePinned(String noteId, bool isPinned) async {
    await (_db.update(_db.notes)..where((n) => n.id.equals(noteId))).write(
      NotesCompanion(
        isPinned: Value(isPinned),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  @override
  Future<List<AttachmentRecord>> getAttachmentsByNoteId(String noteId) {
    return (_db.select(
      _db.attachments,
    )..where((a) => a.noteId.equals(noteId))).get();
  }

  @override
  Future<void> deleteNoteById(String noteId) async {
    await (_db.delete(_db.notes)..where((n) => n.id.equals(noteId))).go();
  }

  @override
  Stream<List<AttachmentRecord>> watchAttachments({
    String? noteId,
    String? taskId,
  }) {
    final query = _db.select(_db.attachments);
    if (noteId != null) {
      query.where((a) => a.noteId.equals(noteId));
    } else if (taskId != null) {
      query.where((a) => a.taskId.equals(taskId));
    }
    query.orderBy([
      (a) => OrderingTerm(expression: a.createdAt, mode: OrderingMode.desc),
    ]);
    return query.watch();
  }

  @override
  Future<void> insertAttachment(AttachmentsCompanion attachment) async {
    await _db.into(_db.attachments).insert(attachment);
  }

  @override
  Future<void> deleteAttachmentById(String attachmentId) async {
    await (_db.delete(
      _db.attachments,
    )..where((a) => a.id.equals(attachmentId))).go();
  }

  @override
  Future<List<SearchResultEntity>> searchFts(String rawQuery) async {
    final ftsQuery = _buildSafeFtsQuery(rawQuery);
    if (ftsQuery.isEmpty) return [];

    final rows = await _db
        .customSelect(
          '''
      SELECT entity_id, entity_type, title, body
      FROM fts_search
      WHERE fts_search MATCH ?
      ORDER BY bm25(fts_search)
      LIMIT 50
      ''',
          variables: [Variable.withString(ftsQuery)],
        )
        .get();

    return rows
        .map(
          (row) => SearchResultEntity(
            entityId: row.read<String>('entity_id'),
            type: SearchEntityType.fromString(row.read<String>('entity_type')),
            title: row.read<String>('title'),
            bodyPreview: row.read<String>('body'),
          ),
        )
        .toList();
  }

  String _buildSafeFtsQuery(String raw) {
    final tokens = raw
        .trim()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .map((t) => '"${t.replaceAll('"', '""')}"*');
    return tokens.join(' ');
  }
}
