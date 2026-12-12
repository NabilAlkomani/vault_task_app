import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_event.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_state.dart';
import 'package:vault_task_app/features/vault/presentation/pages/note_editor_page.dart';

class VaultPage extends StatelessWidget {
  const VaultPage({super.key});

  @override
  Widget build(BuildContext context) {
    final projectsById = context.watch<ProjectsBloc>().state.projectsById;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_note_fab',
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const NoteEditorPage()),
          );
        },
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text('مقالة جديدة'),
      ),
      body: BlocConsumer<VaultBloc, VaultState>(
        listenWhen: (prev, curr) =>
            curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        builder: (context, state) {
          if (state.status == VaultStatus.initial ||
              state.status == VaultStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.notes.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.article_outlined,
                    size: 52,
                    color: Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'خزنة المقالات فارغة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'اكتب مقالاتك وملاحظاتك وأرفق صورك وملفاتك بتشفير كامل محلياً',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: state.notes.length,
            itemBuilder: (context, index) {
              final note = state.notes[index];
              final project = note.projectId != null
                  ? projectsById[note.projectId]
                  : null;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => NoteEditorPage(initialNote: note),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                note.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              tooltip: note.isPinned
                                  ? 'إلغاء التثبيت'
                                  : 'تثبيت',
                              onPressed: () => context.read<VaultBloc>().add(
                                NotePinToggled(
                                  noteId: note.id,
                                  isPinned: !note.isPinned,
                                ),
                              ),
                              icon: Icon(
                                note.isPinned
                                    ? Icons.push_pin_rounded
                                    : Icons.push_pin_outlined,
                                size: 18,
                                color: note.isPinned
                                    ? Theme.of(context).colorScheme.secondary
                                    : const Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                        if (note.plainText.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            note.plainText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF94A3B8),
                              height: 1.4,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            if (project != null) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ProjectStyle.colorFromHex(
                                    project.colorHex,
                                  ).withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  project.name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: ProjectStyle.colorFromHex(
                                      project.colorHex,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Text(
                              DateTimeFormatter.formatDueDate(note.updatedAt),
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF64748B),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
