import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/notifications_cubit.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  Future<void> _pickDailyTime(
    BuildContext context,
    NotificationsSettingsState notifState,
  ) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: notifState.dailyHour,
        minute: notifState.dailyMinute,
      ),
    );
    if (picked == null || !context.mounted) return;

    final tasks = context.read<TasksBloc>().state.tasks;
    await context.read<NotificationsCubit>().updateDailyTime(
      picked.hour,
      picked.minute,
      tasks,
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeCubit>().state;
    final notifState = context.watch<NotificationsCubit>().state;
    final tasksState = context.watch<TasksBloc>().state;
    final remainingCount = tasksState.rootTasks
        .where((t) => !t.isCompleted)
        .length;
    final mutedColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const _SectionTitle('المظهر'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'نمط الألوان',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.dark,
                        label: Text('داكن'),
                        icon: Icon(Icons.dark_mode_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        label: Text('فاتح'),
                        icon: Icon(Icons.light_mode_rounded, size: 18),
                      ),
                      ButtonSegment(
                        value: ThemeMode.system,
                        label: Text('النظام'),
                        icon: Icon(Icons.settings_brightness_rounded, size: 18),
                      ),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (selection) {
                      context.read<ThemeCubit>().setThemeMode(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle('التنبيهات والإشعارات'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.alarm_rounded),
                  title: const Text('تنبيهات مواعيد المهام'),
                  subtitle: Text(
                    'إشعار تلقائي عند حلول موعد أي مهمة (عامة أو ضمن مشروع)',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  value: notifState.taskRemindersEnabled,
                  onChanged: (val) => context
                      .read<NotificationsCubit>()
                      .toggleTaskReminders(val, tasksState.tasks),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_active_outlined),
                  title: const Text('التذكير اليومي بالمهام المتبقية'),
                  subtitle: Text(
                    'يخبرك يومياً بعدد المهام التي لم تنجزها بعد',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  value: notifState.dailySummaryEnabled,
                  onChanged: (val) => context
                      .read<NotificationsCubit>()
                      .toggleDailySummary(val, tasksState.tasks),
                ),
                if (notifState.dailySummaryEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),
                    title: const Text('وقت التذكير اليومي'),
                    trailing: Text(
                      DateTimeFormatter.formatTimeOfDay(
                        notifState.dailyHour,
                        notifState.dailyMinute,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    onTap: () => _pickDailyTime(context, notifState),
                  ),
                ],
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.send_rounded),
                  title: const Text('إرسال إشعار تجريبي الآن'),
                  subtitle: Text(
                    'للتأكد من عمل التنبيهات على جهازك فوراً',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  onTap: () => context
                      .read<NotificationsCubit>()
                      .sendTestNotification(remainingCount),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const _SectionTitle('النسخ الاحتياطي والخصوصية'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.backup_outlined),
                  title: const Text('النسخ الاحتياطي والاستعادة'),
                  subtitle: Text(
                    'تصدير واستعادة ومشاركة النسخة + Google Drive (المرحلة القادمة)',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'سيتم تفعيل النسخ الاحتياطي في المرحلة القادمة مباشرة',
                        ),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(
                    Icons.shield_outlined,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  title: const Text('حماية البيانات المحلية'),
                  subtitle: Text(
                    'جميع مهامك ومقالاتك ومرفقاتك محمية محلياً على جهازك تلقائياً.',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String text;

  const _SectionTitle(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
