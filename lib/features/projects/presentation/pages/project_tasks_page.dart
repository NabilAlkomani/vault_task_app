import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/features/projects/domain/entities/project_entity.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_state.dart';
import 'package:vault_task_app/features/tasks/presentation/pages/task_detail_page.dart';
import 'package:vault_task_app/features/tasks/presentation/widgets/add_task_sheet.dart';
import 'package:vault_task_app/features/tasks/presentation/widgets/task_card.dart';

class ProjectTasksPage extends StatelessWidget {
  final ProjectEntity project;

  const ProjectTasksPage({super.key, required this.project});

  void _openAddTask(BuildContext context) {
    final tasksBloc = context.read<TasksBloc>();
    final projects = context.read<ProjectsBloc>().state.projects;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => AddTaskSheet(
        projects: projects,
        initialProjectId: project.id,
        onSubmit:
            ({
              required title,
              description,
              required priority,
              dueDate,
              projectId,
              estimatedMinutes,
            }) {
              tasksBloc.add(
                TaskAdded(
                  title: title,
                  description: description,
                  priority: priority,
                  dueDate: dueDate,
                  projectId: projectId,
                  estimatedMinutes: estimatedMinutes,
                ),
              );
            },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = ProjectStyle.colorFromHex(project.colorHex);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(
              ProjectStyle.iconFromCode(project.iconCode),
              color: color,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(project.name, overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: color,
        onPressed: () => _openAddTask(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('مهمة للمشروع'),
      ),
      body: BlocBuilder<TasksBloc, TasksState>(
        builder: (context, state) {
          final projectTasks = state.rootTasks
              .where((t) => t.projectId == project.id)
              .toList();

          if (projectTasks.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    ProjectStyle.iconFromCode(project.iconCode),
                    size: 52,
                    color: color.withValues(alpha: 0.6),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'لا توجد مهام داخل هذا المشروع بعد',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
            itemCount: projectTasks.length,
            itemBuilder: (context, index) {
              final task = projectTasks[index];
              final subtasks = state.subtasksOf(task.id);
              return TaskCard(
                task: task,
                subtasksDone: subtasks.where((s) => s.isCompleted).length,
                subtasksTotal: subtasks.length,
                isBlocked: state.isTaskBlocked(task.id),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => TaskDetailPage(taskId: task.id),
                    ),
                  );
                },
                onToggle: (isDone) => context.read<TasksBloc>().add(
                  TaskCompletionToggled(taskId: task.id, isDone: isDone),
                ),
                onDelete: () =>
                    context.read<TasksBloc>().add(TaskDeleted(task.id)),
              );
            },
          );
        },
      ),
    );
  }
}
