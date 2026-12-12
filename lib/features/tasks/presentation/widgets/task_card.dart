import 'package:flutter/material.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';

class TaskCard extends StatelessWidget {
  final TaskEntity task;
  final String? projectName;
  final Color? projectColor;
  final int subtasksDone;
  final int subtasksTotal;
  final bool isBlocked;
  final VoidCallback? onTap;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  const TaskCard({
    super.key,
    required this.task,
    this.projectName,
    this.projectColor,
    this.subtasksDone = 0,
    this.subtasksTotal = 0,
    this.isBlocked = false,
    this.onTap,
    required this.onToggle,
    required this.onDelete,
  });

  Color _priorityColor(TaskPriority priority) {
    return switch (priority) {
      TaskPriority.low => const Color(0xFF64748B),
      TaskPriority.medium => const Color(0xFF3B82F6),
      TaskPriority.high => const Color(0xFFF59E0B),
      TaskPriority.urgent => const Color(0xFFEF4444),
    };
  }

  @override
  Widget build(BuildContext context) {
    final priorityColor = _priorityColor(task.priority);
    final isDone = task.isCompleted;

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.error.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          Icons.delete_outline_rounded,
          color: Theme.of(context).colorScheme.error,
        ),
      ),
      child: Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: IntrinsicHeight(
            child: Row(
              children: [
                Container(width: 4, color: priorityColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: isDone,
                          shape: const CircleBorder(),
                          activeColor: Theme.of(context).colorScheme.secondary,
                          onChanged: (val) => onToggle(val ?? false),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.title,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  decoration: isDone
                                      ? TextDecoration.lineThrough
                                      : null,
                                  color: isDone
                                      ? const Color(0xFF64748B)
                                      : const Color(0xFFF1F5F9),
                                ),
                              ),
                              if (task.description != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  task.description!,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: Color(0xFF94A3B8),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  _MetaChip(
                                    icon: Icons.flag_rounded,
                                    label: task.priority.label,
                                    color: priorityColor,
                                  ),
                                  if (isBlocked && !isDone)
                                    const _MetaChip(
                                      icon: Icons.lock_clock_rounded,
                                      label: 'معلّقة باعتمادية',
                                      color: Color(0xFFEF4444),
                                    ),
                                  if (projectName != null)
                                    _MetaChip(
                                      icon: Icons.folder_rounded,
                                      label: projectName!,
                                      color:
                                          projectColor ??
                                          Theme.of(context)
                                              .colorScheme
                                              .secondary,
                                    ),
                                  if (task.dueDate != null)
                                    _MetaChip(
                                      icon: Icons.schedule_rounded,
                                      label: DateTimeFormatter.formatDueDate(
                                        task.dueDate!,
                                      ),
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  if (task.estimatedMinutes != null ||
                                      task.actualMinutes > 0)
                                    _MetaChip(
                                      icon: Icons.timer_outlined,
                                      label: task.estimatedMinutes != null
                                          ? '${DateTimeFormatter.formatDuration(task.actualMinutes)} / ${DateTimeFormatter.formatDuration(task.estimatedMinutes!)}'
                                          : 'منجز ${DateTimeFormatter.formatDuration(task.actualMinutes)}',
                                      color: const Color(0xFF14B8A6),
                                    ),
                                  if (subtasksTotal > 0)
                                    _MetaChip(
                                      icon: Icons.checklist_rounded,
                                      label: '$subtasksDone/$subtasksTotal',
                                      color: const Color(0xFF94A3B8),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
