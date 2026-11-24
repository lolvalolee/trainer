import 'package:flutter/material.dart';

/// The palette. No screen writes `Color(0xFF...)` of its own — otherwise
/// changing a shade turns into a hunt across the whole project.
abstract final class AppColors {
  static const Color primary = Color(0xFF4C5FD5);
  static const Color primaryDark = Color(0xFF8A97F0);
  static const Color danger = Color(0xFFE05260);
  static const Color success = Color(0xFF2E9E5B);

  static const Color lightBackground = Color(0xFFF6F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightText = Color(0xFF161726);
  static const Color lightMuted = Color(0xFF6E7191);

  static const Color darkBackground = Color(0xFF14151F);
  static const Color darkSurface = Color(0xFF1E2030);
  static const Color darkText = Color(0xFFF2F3F8);
  static const Color darkMuted = Color(0xFF9A9DB5);
}
