import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vault_task_app/core/utils/date_time_formatter.dart';
import 'package:vault_task_app/features/tasks/presentation/bloc/focus_timer_cubit.dart';

class FocusTimerSheet extends StatelessWidget {
  final String taskTitle;
  final int initialMinutes;
  final void Function({
    required DateTime startedAt,
    required int durationSeconds,
    required bool wasCompleted,
  })
  onSaveSession;

  const FocusTimerSheet({
    super.key,
    required this.taskTitle,
    required this.initialMinutes,
    required this.onSaveSession,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => FocusTimerCubit(initialMinutes: initialMinutes),
      child: _FocusTimerBody(
        taskTitle: taskTitle,
        onSaveSession: onSaveSession,
      ),
    );
  }
}

class _FocusTimerBody extends StatelessWidget {
  static const _presets = [15, 25, 45, 60];

  final String taskTitle;
  final void Function({
    required DateTime startedAt,
    required int durationSeconds,
    required bool wasCompleted,
  })
  onSaveSession;

  const _FocusTimerBody({required this.taskTitle, required this.onSaveSession});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FocusTimerCubit, FocusTimerState>(
      listenWhen: (prev, curr) => !prev.isCompleted && curr.isCompleted,
      listener: (context, state) {
        onSaveSession(
          startedAt: state.startedAt ?? DateTime.now(),
          durationSeconds: state.elapsedSeconds,
          wasCompleted: true,
        );
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('أحسنت! تم تسجيل جلسة التركيز في قاعدة البيانات'),
          ),
        );
      },
      builder: (context, state) {
        final cubit = context.read<FocusTimerCubit>();
        final activeMinutes = state.totalSeconds ~/ 60;

        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'مؤقت التركيز (Pomodoro)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                taskTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: 190,
                height: 190,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: state.progress,
                      strokeWidth: 10,
                      backgroundColor: const Color(0xFF232F46),
                      color: Theme.of(context).colorScheme.secondary,
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateTimeFormatter.formatCountdown(
                              state.remainingSeconds,
                            ),
                            style: const TextStyle(
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            state.isRunning ? 'جلسة نشطة' : 'جاهز للبدء',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                children: _presets.map((mins) {
                  return ChoiceChip(
                    label: Text('$mins د'),
                    selected: activeMinutes == mins,
                    onSelected: state.isRunning
                        ? null
                        : (_) => cubit.setDurationMinutes(mins),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.outlined(
                    tooltip: 'إعادة ضبط',
                    onPressed: cubit.reset,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  const SizedBox(width: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 28,
                        vertical: 14,
                      ),
                    ),
                    onPressed: state.isRunning
                        ? cubit.pause
                        : cubit.startOrResume,
                    icon: Icon(
                      state.isRunning
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                    ),
                    label: Text(state.isRunning ? 'إيقاف مؤقت' : 'ابدأ'),
                  ),
                ],
              ),
              if (state.elapsedSeconds > 0) ...[
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () {
                    cubit.pause();
                    onSaveSession(
                      startedAt: state.startedAt ?? DateTime.now(),
                      durationSeconds: state.elapsedSeconds,
                      wasCompleted: false,
                    );
                    Navigator.of(context).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('تم حفظ الوقت المنجز في سجل المهمة'),
                      ),
                    );
                  },
                  icon: const Icon(Icons.save_rounded, size: 18),
                  label: const Text('إنهاء وحفظ الوقت المنجز الآن'),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
