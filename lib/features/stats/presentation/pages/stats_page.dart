import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/projects/presentation/bloc/projects_bloc.dart';
import 'package:vault_task_app/features/projects/presentation/widgets/project_style.dart';
import 'package:vault_task_app/features/tasks/domain/entities/task_entity.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/vault/presentation/bloc/vault_bloc.dart';

import 'dart:math' as math;

import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/stats/lifetime_stats_service.dart';

class StatsPage extends StatefulWidget {
  const StatsPage({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> with WidgetsBindingObserver {
  Timer? _clockTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clockTimer?.cancel();
    super.dispose();
  }

  bool _isTaskOverdue(TaskEntity task, DateTime now) {
    if (task.isCompleted || task.dueDate == null) return false;
    final due = task.dueDate!;
    if (DateTimeFormatter.hasSpecificTime(due)) {
      return due.isBefore(now);
    }
    final endOfDueDay = DateTime(due.year, due.month, due.day, 23, 59, 59);
    return endOfDueDay.isBefore(now);
  }

  @override
  Widget build(BuildContext context) {
    final lifetimeStats = sl<LifetimeStatsService>();

    return ListenableBuilder(
      listenable: lifetimeStats,
      builder: (context, _) {
        final tasksState = context.watch<TasksBloc>().state;
        final projects = context.watch<ProjectsBloc>().state.projects;
        final notesCount = context.watch<VaultBloc>().state.notes.length;

        final allRootTasks = tasksState.rootTasks;
        final currentCompleted = allRootTasks
            .where((t) => t.isCompleted)
            .length;
        final active = allRootTasks.length - currentCompleted;

        final lifetimeCompleted = math.max(
          lifetimeStats.completedTasks,
          currentCompleted,
        );
        final totalHandled = lifetimeCompleted + active;

        final now = DateTime.now();
        final overdue = allRootTasks
            .where((t) => _isTaskOverdue(t, now))
            .length;

        final currentFocusInDb = tasksState.tasks.fold<int>(
          0,
          (sum, t) => sum + t.actualMinutes,
        );
        final totalFocusMinutes = math.max(
          lifetimeStats.focusMinutes,
          currentFocusInDb,
        );

        final completionRate = totalHandled == 0
            ? 0.0
            : lifetimeCompleted / totalHandled;
        final completionPercent = (completionRate * 100).round();

        final colorScheme = Theme.of(context).colorScheme;
        final mutedColor = colorScheme.onSurfaceVariant;
        final trackColor = colorScheme.outlineVariant.withValues(alpha: 0.35);

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // 1. بطاقة سجل الإنجاز الدائم
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    SizedBox(
                      width: 82,
                      height: 82,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: completionRate,
                            strokeWidth: 8,
                            backgroundColor: trackColor,
                            color: colorScheme.secondary,
                            strokeCap: StrokeCap.round,
                          ),
                          Center(
                            child: Text(
                              '$completionPercent%',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'سجل الإنجاز الدائم',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'أنجزت $lifetimeCompleted مهمة منذ تثبيت التطبيق',
                            style: TextStyle(fontSize: 13, color: mutedColor),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            active == 0
                                ? 'لا توجد مهام متبقية حالياً'
                                : 'متبقي حالياً $active مهمة للإنجاز',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 2. شبكة الأرقام السريعة
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: [
                _StatMetricCard(
                  icon: Icons.pending_actions_rounded,
                  color: colorScheme.primary,
                  value: '$active',
                  label: 'مهام متبقية',
                ),
                _StatMetricCard(
                  icon: Icons.warning_amber_rounded,
                  color: overdue > 0
                      ? colorScheme.error
                      : colorScheme.secondary,
                  value: '$overdue',
                  label: 'متأخرة عن الموعد',
                ),
                _StatMetricCard(
                  icon: Icons.timer_rounded,
                  color: colorScheme.secondary,
                  value: totalFocusMinutes == 0
                      ? '0 د'
                      : DateTimeFormatter.formatDuration(totalFocusMinutes),
                  label: 'إجمالي وقت التركيز',
                ),
                _StatMetricCard(
                  icon: Icons.article_rounded,
                  color: const Color(0xFFF59E0B),
                  value: '$notesCount',
                  label: 'المقالات المحفوظة',
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 3. توزيع المهام المتبقية حسب الأولوية
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'المهام المتبقية حسب الأولوية',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...TaskPriority.values.reversed.map((priority) {
                      final count = allRootTasks
                          .where(
                            (t) => !t.isCompleted && t.priority == priority,
                          )
                          .length;
                      final ratio = active == 0 ? 0.0 : count / active;
                      final pColor = switch (priority) {
                        TaskPriority.urgent => const Color(0xFFEF4444),
                        TaskPriority.high => const Color(0xFFF59E0B),
                        TaskPriority.medium => const Color(0xFF3B82F6),
                        TaskPriority.low => const Color(0xFF64748B),
                      };

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  priority.label,
                                  style: const TextStyle(fontSize: 13),
                                ),
                                Text(
                                  '$count',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: pColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: trackColor,
                                color: pColor,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),

            // 4. تقدم المشاريع
            if (projects.isNotEmpty) ...[
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'تقدم المشاريع',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ...projects.map((project) {
                        final pTasks = allRootTasks
                            .where((t) => t.projectId == project.id)
                            .toList();
                        final pDone = pTasks.where((t) => t.isCompleted).length;
                        final ratio = pTasks.isEmpty
                            ? 0.0
                            : pDone / pTasks.length;
                        final pColor = ProjectStyle.colorFromHex(
                          project.colorHex,
                        );

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    ProjectStyle.iconFromCode(project.iconCode),
                                    size: 16,
                                    color: pColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      project.name,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$pDone / ${pTasks.length}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: mutedColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: ratio,
                                  minHeight: 6,
                                  backgroundColor: trackColor,
                                  color: pColor,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _StatMetricCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  final String label;

  const _StatMetricCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 22),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: mutedColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
