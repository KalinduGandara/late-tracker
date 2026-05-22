import 'package:flutter/material.dart';

/// Semantic colors used for status indication across the app.
///
/// These are intentionally separate from the Material [ColorScheme] because
/// they convey domain meaning (on time / slightly late / very late) and must
/// stay readable in both light and dark themes.
class AppColors {
  AppColors._();

  static const Color brandSeed = Color(0xFF4F46E5); // indigo

  static const Color onTime = Color(0xFF16A34A); // green
  static const Color slightlyLate = Color(0xFFF59E0B); // amber
  static const Color veryLate = Color(0xFFEF4444); // red
  static const Color noEntry = Color(0xFF94A3B8); // slate

  static const Color onTimeBg = Color(0x1A16A34A);
  static const Color slightlyLateBg = Color(0x1AF59E0B);
  static const Color veryLateBg = Color(0x1AEF4444);
}
