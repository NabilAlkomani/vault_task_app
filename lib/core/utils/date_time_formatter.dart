class DateTimeFormatter {
  static bool hasSpecificTime(DateTime date) {
    return date.hour != 0 || date.minute != 0 || date.second != 0;
  }

  static String formatTime(DateTime date) {
    return formatTimeOfDay(date.hour, date.minute);
  }

  static String formatTimeOfDay(int hour, int minute) {
    final period = hour >= 12 ? 'م' : 'ص';
    final hour12 = hour % 12 == 0 ? 12 : hour % 12;
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$hour12:$minuteStr $period';
  }

  static String formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    final datePart = switch (diff) {
      0 => 'اليوم',
      1 => 'غداً',
      -1 => 'أمس',
      _ => '${date.year}/${date.month}/${date.day}',
    };

    if (!hasSpecificTime(date)) return datePart;
    return '$datePart • ${formatTime(date)}';
  }

  static String formatDuration(int minutes) {
    if (minutes < 60) return '$minutes د';
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) return '$hours س';
    return '$hours س $mins د';
  }

  static String formatCountdown(int totalSeconds) {
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}
