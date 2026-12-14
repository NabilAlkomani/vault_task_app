import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/notifications/notification_service.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/notifications_cubit.dart';
import 'package:vault_task_app/features/settings/presentation/bloc/theme_cubit.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/tasks_bloc.dart';
import 'package:vault_task_app/features/backup/presentation/pages/backup_page.dart';
import 'package:vault_task_app/core/di/service_locator.dart';
import 'package:vault_task_app/core/security/app_lock_service.dart';
import 'package:vault_task_app/features/settings/presentation/pages/app_lock_settings_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  static const List<(int, String, String)> _preReminderOptions = [
    (
      NotificationService.preReminderAuto,
      'تلقائي (حسب مدة المهمة)',
      '15د / 20د / ساعة / ساعتين تلقائياً حسب مدة المهمة',
    ),
    (
      NotificationService.preReminderOff,
      'معطّل',
      'التنبيه عند حلول موعد المهمة فقط',
    ),
    (10, 'قبل 10 دقائق', 'تنبيه ثابت قبل الموعد بـ 10 دقائق'),
    (15, 'قبل 15 دقيقة', 'تنبيه ثابت قبل الموعد بـ 15 دقيقة'),
    (20, 'قبل 20 دقيقة', 'تنبيه ثابت قبل الموعد بـ 20 دقيقة'),
    (30, 'قبل 30 دقيقة', 'تنبيه ثابت قبل الموعد بنصف ساعة'),
    (60, 'قبل ساعة', 'تنبيه ثابت قبل الموعد بساعة كاملة'),
    (120, 'قبل ساعتين', 'تنبيه ثابت قبل الموعد بساعتين'),
  ];

  String _preReminderLabel(int value) {
    for (final option in _preReminderOptions) {
      if (option.$1 == value) return option.$2;
    }
    return 'قبل $value دقيقة';
  }

  Future<void> _pickPreReminder(BuildContext context, int currentValue) async {
    final cubit = context.read<NotificationsCubit>();
    final tasks = context.read<TasksBloc>().state.tasks;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'التنبيه المبكر قبل موعد المهمة',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _preReminderOptions.length,
                  itemBuilder: (_, index) {
                    final (value, title, subtitle) = _preReminderOptions[index];
                    final isSelected = value == currentValue;
                    return ListTile(
                      leading: Icon(
                        isSelected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      title: Text(title),
                      subtitle: Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      onTap: () {
                        cubit.updatePreReminderMinutes(value, tasks);
                        Navigator.of(sheetContext).pop();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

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
                    'إشعار تلقائي عند حلول موعد أي مهمة عامة أو ضمن مشروع',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  value: notifState.taskRemindersEnabled,
                  onChanged: (val) => context
                      .read<NotificationsCubit>()
                      .toggleTaskReminders(val, tasksState.tasks),
                ),
                if (notifState.taskRemindersEnabled) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.upcoming_outlined),
                    title: const Text('التنبيه المبكر قبل الموعد'),
                    subtitle: Text(
                      _preReminderLabel(notifState.preReminderMinutes),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _pickPreReminder(
                      context,
                      notifState.preReminderMinutes,
                    ),
                  ),
                ],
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
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: const Text('اختبار إشعار مجدول بعد 15 ثانية'),
                  subtitle: Text(
                    'يتحقق من إذن المنبّه الدقيق وعدد التنبيهات المجدولة',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  onTap: () async {
                    final cubit = context.read<NotificationsCubit>();
                    final messenger = ScaffoldMessenger.of(context);
                    await cubit.scheduleTestIn15Seconds();
                    final diag = await cubit.getDiagnostics();
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          'سيصل الإشعار خلال 15 ثانية • '
                          'المنبّه الدقيق: ${diag.exactAlarmsEnabled ? "مفعّل" : "معطّل"} • '
                          'المجدولة حالياً: ${diag.pendingCount}',
                        ),
                      ),
                    );
                  },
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
                    'تصدير ومشاركة النسخة محلياً أو حفظها على Google Drive',
                    style: TextStyle(fontSize: 12, color: mutedColor),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const BackupPage(),
                      ),
                    );
                  },
                ),
                const Divider(height: 1),
                ListenableBuilder(
                  listenable: sl<AppLockService>(),
                  builder: (context, _) {
                    final lock = sl<AppLockService>();
                    final statusText = !lock.isEnabled
                        ? 'معطّل'
                        : lock.isBiometricEnabled
                        ? 'مفعّل • رمز مرور + بصمة'
                        : 'مفعّل • رمز مرور';
                    return ListTile(
                      leading: const Icon(Icons.lock_outline_rounded),
                      title: const Text('قفل التطبيق'),
                      subtitle: Text(
                        statusText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: lock.isEnabled
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: lock.isEnabled
                              ? Theme.of(context).colorScheme.primary
                              : mutedColor,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AppLockSettingsPage(),
                          ),
                        );
                      },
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
