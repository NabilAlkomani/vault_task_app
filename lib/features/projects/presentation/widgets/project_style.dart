import 'package:flutter/material.dart';

class ProjectStyle {
  static const List<String> palette = [
    '#6366F1',
    '#14B8A6',
    '#3B82F6',
    '#F59E0B',
    '#EF4444',
    '#EC4899',
    '#8B5CF6',
    '#10B981',
  ];

  static const Map<int, IconData> icons = {
    0xe2c7: Icons.folder_rounded,
    0xe8f9: Icons.work_rounded,
    0xe80c: Icons.school_rounded,
    0xe86f: Icons.code_rounded,
    0xe88a: Icons.home_rounded,
    0xe52f: Icons.fitness_center_rounded,
    0xe8e5: Icons.trending_up_rounded,
    0xe02f: Icons.menu_book_rounded,
  };

  static IconData iconFromCode(int code) {
    return icons[code] ?? Icons.folder_rounded;
  }

  static Color colorFromHex(String hex) {
    final cleaned = hex.replaceFirst('#', '');
    final value = int.tryParse(
      cleaned.length == 6 ? 'FF$cleaned' : cleaned,
      radix: 16,
    );
    return Color(value ?? 0xFF6366F1);
  }
}
