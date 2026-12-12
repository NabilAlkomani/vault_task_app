import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/features/vault/domain/entities/attachment_entity.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/attachments_cubit.dart';
import 'package:vault_task_app/features/vault/presentation/widgets/encrypted_image_viewer_page.dart';

class EncryptedAttachmentsSection extends StatefulWidget {
  final String? noteId;
  final String? taskId;
  final Future<String?> Function()? onEnsureParentId;

  const EncryptedAttachmentsSection({
    super.key,
    this.noteId,
    this.taskId,
    this.onEnsureParentId,
  });

  @override
  State<EncryptedAttachmentsSection> createState() =>
      _EncryptedAttachmentsSectionState();
}

class _EncryptedAttachmentsSectionState
    extends State<EncryptedAttachmentsSection> {
  late final AttachmentsCubit _cubit;
  String? _resolvedNoteId;

  @override
  void initState() {
    super.initState();
    _cubit = sl<AttachmentsCubit>();
    _resolvedNoteId = widget.noteId;
    _cubit.watch(noteId: _resolvedNoteId, taskId: widget.taskId);
  }

  @override
  void didUpdateWidget(covariant EncryptedAttachmentsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.noteId != oldWidget.noteId ||
        widget.taskId != oldWidget.taskId) {
      _resolvedNoteId = widget.noteId;
      _cubit.watch(noteId: _resolvedNoteId, taskId: widget.taskId);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  Future<void> _pickAndEncryptFile() async {
    var targetNoteId = _resolvedNoteId;
    final targetTaskId = widget.taskId;

    if (targetNoteId == null && targetTaskId == null) {
      if (widget.onEnsureParentId == null) return;
      targetNoteId = await widget.onEnsureParentId!();
      if (targetNoteId == null) return;
      _resolvedNoteId = targetNoteId;
      _cubit.watch(noteId: targetNoteId);
    }

    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;

    final file = files.first;
    final path = file.path;
    if (path == null) return;

    await _cubit.attachFile(
      sourcePath: path,
      originalName: file.name,
      noteId: targetNoteId,
      taskId: targetTaskId,
    );
  }

  Future<void> _openAttachment(AttachmentEntity attachment) async {
    final result = await _cubit.decryptFile(attachment);
    if (!mounted) return;

    result.fold(
      (failure) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
      (bytes) {
        if (attachment.isImage) {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EncryptedImageViewerPage(
                title: attachment.originalName,
                imageBytes: bytes,
              ),
            ),
          );
          return;
        }

        final isText =
            attachment.mimeType.startsWith('text/') ||
            attachment.mimeType == 'application/json';
        final textPreview = isText
            ? utf8.decode(bytes, allowMalformed: true)
            : null;

        showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              attachment.originalName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.verified_user_rounded,
                        size: 18,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                      const SizedBox(width: 6),
                      const Expanded(
                        child: Text(
                          'تم فك التشفير والتحقق من سلامة الملف (AES-256-GCM)',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'النوع: ${attachment.mimeType}\n'
                    'الحجم: ${_formatSize(attachment.sizeBytes)}\n'
                    'SHA-256: ${attachment.sha256Hash.substring(0, 16)}...',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  if (textPreview != null) ...[
                    const Divider(height: 20),
                    SelectableText(
                      textPreview.length > 1500
                          ? '${textPreview.substring(0, 1500)}...'
                          : textPreview,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  IconData _iconForAttachment(AttachmentEntity attachment) {
    if (attachment.isImage) return Icons.image_rounded;
    if (attachment.isPdf) return Icons.picture_as_pdf_rounded;
    return Icons.insert_drive_file_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AttachmentsCubit, AttachmentsState>(
      bloc: _cubit,
      listenWhen: (prev, curr) =>
          curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
      },
      builder: (context, state) {
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.enhanced_encryption_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.secondary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'المرفقات المشفرة (${state.attachments.length})',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: state.isEncrypting
                          ? null
                          : _pickAndEncryptFile,
                      icon: state.isEncrypting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.attach_file_rounded, size: 18),
                      label: Text(
                        state.isEncrypting ? 'جاري التشفير...' : 'إرفاق ملف',
                      ),
                    ),
                  ],
                ),
                if (state.attachments.isEmpty)
                  const Text(
                    'أرفق صوراً أو مستندات؛ يتم تشفيرها تلقائياً بـ AES-256-GCM قبل الحفظ.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                  )
                else
                  ...state.attachments.map(
                    (att) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primary
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _iconForAttachment(att),
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      title: Text(
                        att.originalName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        '${_formatSize(att.sizeBytes)} • مشفر محلياً',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF94A3B8),
                        ),
                      ),
                      onTap: () => _openAttachment(att),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        onPressed: () => _cubit.removeAttachment(att),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
