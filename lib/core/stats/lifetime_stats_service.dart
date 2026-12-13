import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LifetimeStatsService extends ChangeNotifier {
  static const _completedKey = 'stats_lifetime_completed_tasks';
  static const _focusMinutesKey = 'stats_lifetime_focus_minutes';

  final SharedPreferences _prefs;
  int _completedTasks;
  int _focusMinutes;

  LifetimeStatsService(this._prefs)
    : _completedTasks = _prefs.getInt(_completedKey) ?? 0,
      _focusMinutes = _prefs.getInt(_focusMinutesKey) ?? 0;

  int get completedTasks => _completedTasks;
  int get focusMinutes => _focusMinutes;

  /// يضمن عدم ضياع المهام المكتملة سابقاً عند أول تشغيل بعد التحديث
  Future<void> initializeIfNeeded({
    required int currentCompletedTasks,
    required int currentFocusMinutes,
  }) async {
    var changed = false;

    if (!_prefs.containsKey(_completedKey) ||
        _completedTasks < currentCompletedTasks) {
      _completedTasks = math.max(_completedTasks, currentCompletedTasks);
      await _prefs.setInt(_completedKey, _completedTasks);
      changed = true;
    }

    if (!_prefs.containsKey(_focusMinutesKey) ||
        _focusMinutes < currentFocusMinutes) {
      _focusMinutes = math.max(_focusMinutes, currentFocusMinutes);
      await _prefs.setInt(_focusMinutesKey, _focusMinutes);
      changed = true;
    }

    if (changed) notifyListeners();
  }

  Future<void> incrementCompletedTasks() async {
    _completedTasks += 1;
    notifyListeners();
    await _prefs.setInt(_completedKey, _completedTasks);
  }

  Future<void> decrementCompletedTasks() async {
    if (_completedTasks <= 0) return;
    _completedTasks -= 1;
    notifyListeners();
    await _prefs.setInt(_completedKey, _completedTasks);
  }

  Future<void> addFocusMinutes(int minutes) async {
    if (minutes <= 0) return;
    _focusMinutes += minutes;
    notifyListeners();
    await _prefs.setInt(_focusMinutesKey, _focusMinutes);
  }

  Future<void> restoreStats({
    required int completedTasks,
    required int focusMinutes,
  }) async {
    _completedTasks = math.max(0, completedTasks);
    _focusMinutes = math.max(0, focusMinutes);
    notifyListeners();
    await _prefs.setInt(_completedKey, _completedTasks);
    await _prefs.setInt(_focusMinutesKey, _focusMinutes);
  }
}
