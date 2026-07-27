import 'package:flutter/material.dart';

abstract final class AppColors {
  // Brand
  static const Color primary = Color(0xFF007A33);
  static const Color primaryLight = Color(0xFF00A044);
  static const Color secondary = Color(0xFFFFD700);
  static const Color secondaryForeground = Color(0xFF1A1A1A);

  // Semantic — NO BLUE. UAC palette: vert + or + rouge
  static const Color success = Color(0xFF007A33);
  static const Color warning = Color(0xFFFFD700);
  static const Color error = Color(0xFFD21034);
  // « info » remplacé par vert émeraude (cohérent avec le logo UAC)
  static const Color info = Color(0xFF059669);
  static const Color accent = Color(0xFFD97706); // ambre/or foncé pour variante

  // Neutrals
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color muted = Color(0xFF94A3B8);
  static const Color onSurface = Color(0xFF1E293B);
  static const Color onSurfaceMuted = Color(0xFF64748B);

  // Dark theme
  static const Color darkBackground = Color(0xFF0F172A);
  static const Color darkSurface = Color(0xFF1E293B);
  static const Color darkSurfaceVariant = Color(0xFF334155);
  static const Color darkBorder = Color(0xFF475569);
  static const Color darkOnSurface = Color(0xFFF1F5F9);
  static const Color darkOnSurfaceMuted = Color(0xFF94A3B8);

  // Status chips
  static const Color activeChip = Color(0xFFDCFCE7);
  static const Color activeChipText = Color(0xFF166534);
  static const Color inactiveChip = Color(0xFFFEE2E2);
  static const Color inactiveChipText = Color(0xFF991B1B);
  static const Color pendingChip = Color(0xFFFEF9C3);
  static const Color pendingChipText = Color(0xFF854D0E);
}
