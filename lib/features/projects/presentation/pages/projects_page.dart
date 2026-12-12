import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_event.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_state.dart';
import 'package:vault_task_app/features/projects/presentation/pages/project_tasks_page.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/add_project_sheet.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';

class ProjectsPage extends StatelessWidget {
  const ProjectsPage({super.key});

  void _openAddProjectSheet(BuildContext context) {
    final bloc = context.read<ProjectsBloc>();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddProjectSheet(
        onSubmit: ({required name, required colorHex, required iconCode}) {
          bloc.add(
            ProjectAdded(name: name, colorHex: colorHex, iconCode: iconCode),
          );
        },
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProjectEntity project,
  ) async {
    final bloc = context.read<ProjectsBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف المشروع؟'),
        content: Text(
          'سيتم حذف مشروع "${project.name}". لن تُحذف مهامه، بل ستعود تلقائياً إلى صندوق الوارد.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      bloc.add(ProjectDeleted(project.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final allTasks = context.watch<TasksBloc>().state.rootTasks;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_project_fab',
        onPressed: () => _openAddProjectSheet(context),
        icon: const Icon(Icons.create_new_folder_rounded),
        label: const Text('مشروع جديد'),
      ),
      body: BlocConsumer<ProjectsBloc, ProjectsState>(
        listenWhen: (prev, curr) =>
            curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        builder: (context, state) {
          if (state.status == ProjectsStatus.initial ||
              state.status == ProjectsStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.projects.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.folder_copy_outlined,
                    size: 52,
                    color: Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'لا توجد مشاريع بعد',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'نظّم مهامك داخل مشاريع مخصصة بألوان وأيقونات مميزة',
                    style: TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: state.projects.length,
            itemBuilder: (context, index) {
              final project = state.projects[index];
              final projectTasks = allTasks
                  .where((t) => t.projectId == project.id)
                  .toList();
              final doneCount = projectTasks.where((t) => t.isCompleted).length;
              final progress = projectTasks.isEmpty
                  ? 0.0
                  : doneCount / projectTasks.length;
              final color = ProjectStyle.colorFromHex(project.colorHex);

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ProjectTasksPage(project: project),
                      ),
                    );
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                ProjectStyle.iconFromCode(project.iconCode),
                                color: color,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    project.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$doneCount من ${projectTasks.length} مهام مكتملة',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF94A3B8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => _confirmDelete(context, project),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 6,
                            backgroundColor: const Color(0xFF232F46),
                            color: color,
                          ),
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
