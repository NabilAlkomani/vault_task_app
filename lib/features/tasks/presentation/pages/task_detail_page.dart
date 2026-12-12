import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_event.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_state.dart';
import 'package:vault_task_app/features/tasks/presentation/widgets/add_task_sheet.dart';
import 'package:vault_task_app/features/tasks/presentation/widgets/focus_timer_sheet.dart';
import 'package:vault_task_app/features/vault/presentation/widgets/encrypted_attachments_section.dart';

class TaskDetailPage extends StatefulWidget {
  final String taskId;

  const TaskDetailPage({super.key, required this.taskId});

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  final _subtaskController = TextEditingController();

  @override
  void dispose() {
    _subtaskController.dispose();
    super.dispose();
  }

  void _openEditSheet(BuildContext context, TaskEntity task) {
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
        initialTask: task,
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
                TaskUpdated(
                  task.copyWith(
                    title: title,
                    description: description,
                    clearDescription:
                        description == null || description.isEmpty,
                    priority: priority,
                    dueDate: dueDate,
                    clearDueDate: dueDate == null,
                    projectId: projectId,
                    clearProjectId: projectId == null,
                    estimatedMinutes: estimatedMinutes,
                    clearEstimatedMinutes: estimatedMinutes == null,
                  ),
                ),
              );
            },
      ),
    );
  }

  void _openFocusTimer(BuildContext context, TaskEntity task) {
    final bloc = context.read<TasksBloc>();
    final defaultMinutes =
        (task.estimatedMinutes != null && task.estimatedMinutes! <= 90)
        ? task.estimatedMinutes!
        : 25;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => FocusTimerSheet(
        taskTitle: task.title,
        initialMinutes: defaultMinutes,
        onSaveSession:
            ({
              required startedAt,
              required durationSeconds,
              required wasCompleted,
            }) {
              bloc.add(
                TaskFocusSessionLogged(
                  taskId: task.id,
                  startedAt: startedAt,
                  durationSeconds: durationSeconds,
                  wasCompleted: wasCompleted,
                ),
              );
            },
      ),
    );
  }

  void _openAddDependencySheet(
    BuildContext context,
    TaskEntity task,
    TasksState state,
  ) {
    final bloc = context.read<TasksBloc>();
    final currentDepIds = (state.dependenciesByTaskId[task.id] ?? const [])
        .toSet();
    final candidates = state.rootTasks
        .where((t) => t.id != task.id && !currentDepIds.contains(t.id))
        .toList();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        if (candidates.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'لا توجد مهام أخرى متاحة لربطها كاعتمادية حالياً.',
              textAlign: TextAlign.center,
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'اختر مهمة يجب إنجازها أولاً',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: candidates.length,
                  itemBuilder: (_, index) {
                    final candidate = candidates[index];
                    return ListTile(
                      leading: Icon(
                        candidate.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: candidate.isCompleted
                            ? Theme.of(context).colorScheme.secondary
                            : const Color(0xFF94A3B8),
                      ),
                      title: Text(candidate.title),
                      onTap: () {
                        bloc.add(
                          TaskDependencyAdded(
                            taskId: task.id,
                            dependsOnTaskId: candidate.id,
                          ),
                        );
                        Navigator.of(sheetContext).pop();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _addSubtask(BuildContext context, TaskEntity parent) {
    final title = _subtaskController.text.trim();
    if (title.isEmpty) return;

    context.read<TasksBloc>().add(
      TaskAdded(
        title: title,
        parentTaskId: parent.id,
        projectId: parent.projectId,
        priority: parent.priority,
      ),
    );
    _subtaskController.clear();
  }

  @override
  Widget build(BuildContext context) {
    final projectsById = context.watch<ProjectsBloc>().state.projectsById;

    return BlocBuilder<TasksBloc, TasksState>(
      builder: (context, state) {
        final task = state.taskById(widget.taskId);
        if (task == null) {
          return const Scaffold(
            body: Center(child: Text('لم تعد هذه المهمة موجودة')),
          );
        }

        final project = task.projectId != null
            ? projectsById[task.projectId]
            : null;
        final subtasks = state.subtasksOf(task.id);
        final dependencies = state.dependenciesOf(task.id);
        final isBlocked = state.isTaskBlocked(task.id);
        final timeProgress =
            (task.estimatedMinutes != null && task.estimatedMinutes! > 0)
            ? (task.actualMinutes / task.estimatedMinutes!).clamp(0.0, 1.0)
            : 0.0;

        return Scaffold(
          appBar: AppBar(
            title: const Text('تفاصيل المهمة'),
            actions: [
              IconButton(
                tooltip: 'تعديل المهمة',
                onPressed: () => _openEditSheet(context, task),
                icon: const Icon(Icons.edit_rounded),
              ),
              IconButton(
                tooltip: 'حذف المهمة',
                onPressed: () {
                  context.read<TasksBloc>().add(TaskDeleted(task.id));
                  Navigator.of(context).pop();
                },
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: Theme.of(context).colorScheme.error,
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // 1. بطاقة البيانات الأساسية
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(
                            value: task.isCompleted,
                            shape: const CircleBorder(),
                            activeColor: Theme.of(context)
                                .colorScheme
                                .secondary,
                            onChanged: (val) => context.read<TasksBloc>().add(
                              TaskCompletionToggled(
                                taskId: task.id,
                                isDone: val ?? false,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (task.description != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          task.description!,
                          style: const TextStyle(
                            fontSize: 14,
                            color: Color(0xFF94A3B8),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Chip(
                            avatar: const Icon(Icons.flag_rounded, size: 16),
                            label: Text('الأولوية: ${task.priority.label}'),
                          ),
                          if (project != null)
                            Chip(
                              avatar: Icon(
                                ProjectStyle.iconFromCode(project.iconCode),
                                size: 16,
                                color: ProjectStyle.colorFromHex(
                                  project.colorHex,
                                ),
                              ),
                              label: Text(project.name),
                            ),
                          if (task.dueDate != null)
                            Chip(
                              avatar: const Icon(
                                Icons.schedule_rounded,
                                size: 16,
                              ),
                              label: Text(
                                DateTimeFormatter.formatDueDate(task.dueDate!),
                              ),
                            ),
                        ],
                      ),
                      if (isBlocked && !task.isCompleted) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.error
                                .withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.lock_clock_rounded,
                                size: 18,
                                color: Theme.of(context).colorScheme.error,
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'هذه المهمة معلّقة؛ أكمل المهام التي تعتمد عليها أولاً.',
                                  style: TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 2. بطاقة الوقت ومؤقت التركيز
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'تتبع الوقت والتركيز',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _openFocusTimer(context, task),
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: const Text('جلسة تركيز'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'المنجز فعلياً: ${DateTimeFormatter.formatDuration(task.actualMinutes)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                          Text(
                            task.estimatedMinutes == null
                                ? 'المدة المحددة: غير محددة'
                                : 'المحدد: ${DateTimeFormatter.formatDuration(task.estimatedMinutes!)}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      if (task.estimatedMinutes != null) ...[
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: timeProgress,
                            minHeight: 7,
                            backgroundColor: const Color(0xFF232F46),
                            color: Theme.of(context).colorScheme.secondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 3. المهام الفرعية (Subtasks)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'المهام الفرعية (${subtasks.where((s) => s.isCompleted).length}/${subtasks.length})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _subtaskController,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _addSubtask(context, task),
                              decoration: const InputDecoration(
                                hintText: 'أضف خطوة فرعية...',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: () => _addSubtask(context, task),
                            icon: const Icon(Icons.add_rounded),
                          ),
                        ],
                      ),
                      if (subtasks.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        ...subtasks.map(
                          (sub) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Checkbox(
                              value: sub.isCompleted,
                              shape: const CircleBorder(),
                              onChanged: (val) => context.read<TasksBloc>().add(
                                TaskCompletionToggled(
                                  taskId: sub.id,
                                  isDone: val ?? false,
                                ),
                              ),
                            ),
                            title: Text(
                              sub.title,
                              style: TextStyle(
                                decoration: sub.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                                color: sub.isCompleted
                                    ? const Color(0xFF64748B)
                                    : null,
                              ),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close_rounded, size: 18),
                              onPressed: () => context.read<TasksBloc>().add(
                                TaskDeleted(sub.id),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 4. اعتماديات المهمة (Dependencies)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'تعتمد على إكمال',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () =>
                                _openAddDependencySheet(context, task, state),
                            icon: const Icon(Icons.link_rounded, size: 18),
                            label: const Text('ربط مهمة'),
                          ),
                        ],
                      ),
                      if (dependencies.isEmpty)
                        const Text(
                          'لا توجد اعتماديات؛ يمكنك البدء بهذه المهمة فوراً.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF94A3B8),
                          ),
                        )
                      else
                        ...dependencies.map(
                          (dep) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              dep.isCompleted
                                  ? Icons.check_circle_rounded
                                  : Icons.hourglass_top_rounded,
                              color: dep.isCompleted
                                  ? Theme.of(context).colorScheme.secondary
                                  : const Color(0xFFF59E0B),
                            ),
                            title: Text(dep.title),
                            subtitle: Text(
                              dep.isCompleted ? 'مكتملة' : 'قيد الانتظار',
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: IconButton(
                              icon: const Icon(
                                Icons.link_off_rounded,
                                size: 18,
                              ),
                              onPressed: () => context.read<TasksBloc>().add(
                                TaskDependencyRemoved(
                                  taskId: task.id,
                                  dependsOnTaskId: dep.id,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 5. المرفقات المشفرة للمهمة (AES-256-GCM)
              EncryptedAttachmentsSection(taskId: task.id),
            ],
          ),
        );
      },
    );
  }
}
