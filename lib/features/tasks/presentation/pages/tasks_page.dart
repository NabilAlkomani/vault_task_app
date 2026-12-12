import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_state.dart';
import 'package:vault_task_app/features/tasks/presentation/pages/task_detail_page.dart';
import 'package:vault_task_app/features/tasks/presentation/widgets/add_task_sheet.dart';
import 'package:vault_task_app/features/tasks/presentation/widgets/task_card.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  void _openAddTaskSheet(BuildContext context) {
    final bloc = context.read<TasksBloc>();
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
        onSubmit:
            ({
              required title,
              description,
              required priority,
              dueDate,
              projectId,
              estimatedMinutes,
            }) {
              bloc.add(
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
    final projectsById = context.watch<ProjectsBloc>().state.projectsById;

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_task_fab',
        onPressed: () => _openAddTaskSheet(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('مهمة جديدة'),
      ),
      body: BlocConsumer<TasksBloc, TasksState>(
        listenWhen: (prev, curr) =>
            curr.errorMessage != null && curr.errorMessage != prev.errorMessage,
        listener: (context, state) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(state.errorMessage!)));
        },
        builder: (context, state) {
          if (state.status == TasksStatus.initial ||
              state.status == TasksStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          final tasks = state.filteredTasks;
          final progress = state.totalCount == 0
              ? 0.0
              : state.completedCount / state.totalCount;

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'تقدّم الإنجاز',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${state.completedCount} / ${state.totalCount}',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Theme.of(context).colorScheme.secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: progress,
                            minHeight: 8,
                            backgroundColor: const Color(0xFF232F46),
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'الكل',
                      selected: state.filter == TaskFilter.all,
                      onTap: () => context.read<TasksBloc>().add(
                        const TasksFilterChanged(TaskFilter.all),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'النشطة',
                      selected: state.filter == TaskFilter.active,
                      onTap: () => context.read<TasksBloc>().add(
                        const TasksFilterChanged(TaskFilter.active),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'المكتملة',
                      selected: state.filter == TaskFilter.completed,
                      onTap: () => context.read<TasksBloc>().add(
                        const TasksFilterChanged(TaskFilter.completed),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: tasks.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified_outlined,
                              size: 52,
                              color: Theme.of(context).colorScheme.primary
                                  .withValues(alpha: 0.6),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'لا توجد مهام هنا بعد',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'اضغط على "مهمة جديدة" لإضافة أول مهمة مشفرة محلياً',
                              style: TextStyle(
                                fontSize: 13,
                                color: Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                        itemCount: tasks.length,
                        itemBuilder: (context, index) {
                          final task = tasks[index];
                          final project = task.projectId != null
                              ? projectsById[task.projectId]
                              : null;
                          final subtasks = state.subtasksOf(task.id);
                          return TaskCard(
                            task: task,
                            projectName: project?.name,
                            projectColor: project != null
                                ? ProjectStyle.colorFromHex(project.colorHex)
                                : null,
                            subtasksDone: subtasks
                                .where((s) => s.isCompleted)
                                .length,
                            subtasksTotal: subtasks.length,
                            isBlocked: state.isTaskBlocked(task.id),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) =>
                                      TaskDetailPage(taskId: task.id),
                                ),
                              );
                            },
                            onToggle: (isDone) => context.read<TasksBloc>().add(
                              TaskCompletionToggled(
                                taskId: task.id,
                                isDone: isDone,
                              ),
                            ),
                            onDelete: () => context.read<TasksBloc>().add(
                              TaskDeleted(task.id),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    );
  }
}
