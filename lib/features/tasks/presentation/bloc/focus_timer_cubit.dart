import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class FocusTimerState extends Equatable {
  final int totalSeconds;
  final int remainingSeconds;
  final int elapsedSeconds;
  final bool isRunning;
  final bool isCompleted;
  final DateTime? startedAt;

  const FocusTimerState({
    required this.totalSeconds,
    required this.remainingSeconds,
    this.elapsedSeconds = 0,
    this.isRunning = false,
    this.isCompleted = false,
    this.startedAt,
  });

  double get progress => totalSeconds == 0
      ? 0.0
      : (totalSeconds - remainingSeconds) / totalSeconds;

  FocusTimerState copyWith({
    int? totalSeconds,
    int? remainingSeconds,
    int? elapsedSeconds,
    bool? isRunning,
    bool? isCompleted,
    DateTime? startedAt,
    bool clearStartedAt = false,
  }) {
    return FocusTimerState(
      totalSeconds: totalSeconds ?? this.totalSeconds,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      isRunning: isRunning ?? this.isRunning,
      isCompleted: isCompleted ?? this.isCompleted,
      startedAt: clearStartedAt ? null : (startedAt ?? this.startedAt),
    );
  }

  @override
  List<Object?> get props => [
    totalSeconds,
    remainingSeconds,
    elapsedSeconds,
    isRunning,
    isCompleted,
    startedAt,
  ];
}

class FocusTimerCubit extends Cubit<FocusTimerState> {
  Timer? _timer;

  FocusTimerCubit({int initialMinutes = 25})
    : super(
        FocusTimerState(
          totalSeconds: initialMinutes * 60,
          remainingSeconds: initialMinutes * 60,
        ),
      );

  void setDurationMinutes(int minutes) {
    _timer?.cancel();
    final seconds = minutes * 60;
    emit(FocusTimerState(totalSeconds: seconds, remainingSeconds: seconds));
  }

  void startOrResume() {
    if (state.isRunning || state.remainingSeconds <= 0) return;

    emit(
      state.copyWith(
        isRunning: true,
        isCompleted: false,
        startedAt: state.startedAt ?? DateTime.now(),
      ),
    );

    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      final nextRemaining = state.remainingSeconds - 1;
      final nextElapsed = state.elapsedSeconds + 1;

      if (nextRemaining <= 0) {
        _timer?.cancel();
        emit(
          state.copyWith(
            remainingSeconds: 0,
            elapsedSeconds: nextElapsed,
            isRunning: false,
            isCompleted: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            remainingSeconds: nextRemaining,
            elapsedSeconds: nextElapsed,
          ),
        );
      }
    });
  }

  void pause() {
    _timer?.cancel();
    emit(state.copyWith(isRunning: false));
  }

  void reset() {
    _timer?.cancel();
    emit(
      FocusTimerState(
        totalSeconds: state.totalSeconds,
        remainingSeconds: state.totalSeconds,
      ),
    );
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
