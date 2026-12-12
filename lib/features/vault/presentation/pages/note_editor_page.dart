import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/vault/domain/entities/note_entity.dart';
import 'package:vault_task_app/features/vault/domain/usecases/note_usecases.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_event.dart';
import 'package:vault_task_app/features/vault/presentation/widgets/encrypted_attachments_section.dart';

class NoteEditorPage extends StatefulWidget {
  final NoteEntity? initialNote;

  const NoteEditorPage({super.key, this.initialNote});

  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  final _saveNoteUseCase = sl<SaveNoteUseCase>();

  late final TextEditingController _titleController;
  late final QuillController _quillController;
  final FocusNode _editorFocusNode = FocusNode();

  NoteEntity? _currentNote;
  String? _selectedProjectId;
  bool _isPinned = false;
  bool _showToolbar = false;
  bool _isSaving = false;
  bool _isDirty = false;
  Timer? _autoSaveTimer;

  @override
  void initState() {
    super.initState();
    _currentNote = widget.initialNote;
    _selectedProjectId = widget.initialNote?.projectId;
    _isPinned = widget.initialNote?.isPinned ?? false;
    _titleController = TextEditingController(
      text: widget.initialNote?.title ?? '',
    );
    _quillController = _buildQuillController(widget.initialNote?.contentJson);

    _titleController.addListener(_onContentChanged);
    _quillController.addListener(_onContentChanged);
  }

  QuillController _buildQuillController(String? contentJson) {
    if (contentJson == null ||
        contentJson.trim().isEmpty ||
        contentJson == '[]') {
      return QuillController.basic();
    }
    try {
      final decoded = jsonDecode(contentJson);
      if (decoded is List && decoded.isNotEmpty) {
        return QuillController(
          document: Document.fromJson(decoded),
          selection: const TextSelection.collapsed(offset: 0),
        );
      }
    } catch (_) {}
    return QuillController.basic();
  }

  void _onContentChanged() {
    _isDirty = true;
    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(milliseconds: 1200), () {
      if (_titleController.text.trim().isNotEmpty) {
        _saveNote(silent: true);
      }
    });
  }

  Future<String?> _saveNote({
    bool silent = false,
    bool allowUntitled = false,
  }) async {
    _autoSaveTimer?.cancel();
    var title = _titleController.text.trim();
    if (title.isEmpty) {
      if (allowUntitled) {
        title = 'مقالة بدون عنوان';
        _titleController.text = title;
      } else {
        if (!silent && mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('أدخل عنواناً للمقالة أولاً')),
          );
        }
        return null;
      }
    }

    if (mounted) setState(() => _isSaving = true);

    final contentJson = jsonEncode(
      _quillController.document.toDelta().toJson(),
    );
    final plainText = _quillController.document.toPlainText().trim();

    final result = await _saveNoteUseCase(
      SaveNoteParams(
        existingNote: _currentNote,
        title: title,
        contentJson: contentJson,
        plainText: plainText,
        projectId: _selectedProjectId,
        isPinned: _isPinned,
      ),
    );

    if (!mounted) return null;

    return result.fold(
      (failure) {
        setState(() => _isSaving = false);
        if (!silent) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(failure.message)));
        }
        return null;
      },
      (saved) {
        setState(() {
          _currentNote = saved;
          _isSaving = false;
          _isDirty = false;
        });
        if (!silent) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('تم حفظ المقالة')));
        }
        return saved.id;
      },
    );
  }

  void _openAttachmentsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
        child: SingleChildScrollView(
          child: EncryptedAttachmentsSection(
            noteId: _currentNote?.id,
            onEnsureParentId: () =>
                _saveNote(silent: true, allowUntitled: true),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _autoSaveTimer?.cancel();
    _titleController.removeListener(_onContentChanged);
    _quillController.removeListener(_onContentChanged);
    _titleController.dispose();
    _quillController.dispose();
    _editorFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final projects = context.watch<ProjectsBloc>().state.projects;
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _isDirty && _titleController.text.trim().isNotEmpty) {
          _saveNote(silent: true);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_currentNote == null ? 'مقالة جديدة' : 'تحرير المقالة'),
          actions: [
            IconButton(
              tooltip: _showToolbar ? 'إخفاء التنسيق' : 'أدوات التنسيق',
              onPressed: () => setState(() => _showToolbar = !_showToolbar),
              icon: Icon(
                Icons.text_format_rounded,
                color: _showToolbar ? colorScheme.secondary : null,
              ),
            ),
            IconButton(
              tooltip: 'المرفقات',
              onPressed: _openAttachmentsSheet,
              icon: const Icon(Icons.attach_file_rounded),
            ),
            IconButton(
              tooltip: _isPinned ? 'إلغاء التثبيت' : 'تثبيت المقالة',
              onPressed: () {
                setState(() => _isPinned = !_isPinned);
                _onContentChanged();
              },
              icon: Icon(
                _isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                color: _isPinned ? colorScheme.secondary : null,
              ),
            ),
            if (_currentNote != null)
              IconButton(
                tooltip: 'حذف المقالة',
                onPressed: () {
                  context.read<VaultBloc>().add(NoteDeleted(_currentNote!.id));
                  Navigator.of(context).pop();
                },
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: colorScheme.error,
                ),
              ),
            IconButton(
              tooltip: 'حفظ',
              onPressed: _isSaving ? null : () => _saveNote(silent: false),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_rounded),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: TextField(
                controller: _titleController,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _editorFocusNode.requestFocus(),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  hintText: 'عنوان المقالة...',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.symmetric(vertical: 6),
                ),
              ),
            ),
            if (projects.isNotEmpty)
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: ChoiceChip(
                        label: const Text('عام'),
                        selected: _selectedProjectId == null,
                        onSelected: (_) {
                          setState(() => _selectedProjectId = null);
                          _onContentChanged();
                        },
                      ),
                    ),
                    ...projects.map((project) {
                      final color = ProjectStyle.colorFromHex(project.colorHex);
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          avatar: Icon(
                            ProjectStyle.iconFromCode(project.iconCode),
                            size: 16,
                            color: color,
                          ),
                          label: Text(project.name),
                          selected: _selectedProjectId == project.id,
                          onSelected: (_) {
                            setState(() => _selectedProjectId = project.id);
                            _onContentChanged();
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            const Divider(height: 12),
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => _editorFocusNode.requestFocus(),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: QuillEditor.basic(
                    controller: _quillController,
                    focusNode: _editorFocusNode,
                    config: const QuillEditorConfig(
                      placeholder: 'اكتب محتوى المقالة أو الملاحظة هنا...',
                    ),
                  ),
                ),
              ),
            ),
            if (_showToolbar)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                child: QuillSimpleToolbar(
                  controller: _quillController,
                  config: const QuillSimpleToolbarConfig(
                    multiRowsDisplay: false,
                    showDividers: false,
                    showFontFamily: false,
                    showFontSize: false,
                    showSmallButton: false,
                    showStrikeThrough: false,
                    showInlineCode: false,
                    showColorButton: false,
                    showBackgroundColorButton: false,
                    showClearFormat: false,
                    showAlignmentButtons: false,
                    showCodeBlock: false,
                    showIndent: false,
                    showLink: false,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
