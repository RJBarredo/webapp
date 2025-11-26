import 'package:flutter/material.dart';

class AppColors {
  // Primary colors
  static const Color primary = Color(0xFF32576b);
  static const Color secondary = Color(0xFF95bfd4);
  static const Color accent = Color(0xFF6f96ab);
  static const Color highlight = Color(0xFFfec452);
  static const Color dark = Color(0xFF121e24);

  // UI colors
  static const Color background = Color(0xFFF5F7FA);
  static const Color cardBackground = Colors.white;
  static const Color textPrimary = Color(0xFF121e24);
  static const Color textSecondary = Color(0xFF6f96ab);
  static const Color error = Color(0xFFEF4444);
  static const Color success = Color(0xFF10B981);

  // Gradient
  static LinearGradient get primaryGradient => const LinearGradient(
    colors: [primary, accent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static LinearGradient get lightGradient => const LinearGradient(
    colors: [secondary, Color(0xFFB8D8E8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}