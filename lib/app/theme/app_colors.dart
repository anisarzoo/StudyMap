import 'package:flutter/material.dart';

/// Semantic, calm academic palette for StudyMap.
///
/// Neutrals carry most of the interface; [primary] is reserved for the active
/// action, selected state, and focus accent. Semantic hues are slightly muted
/// so light and dark modes stay restful during long study sessions.
class AppColors {
  // Brand (Calm Ink-Indigo)
  static const primary = Color(0xFF3E4CC9);
  static const primaryLight = Color(0xFF7D89FF);
  static const primaryDark = Color(0xFF2B37A3);

  // Focus Sanctuary (deep slate-navy used on the dedicated timer screen)
  static const focusCanvas = Color(0xFF141824);
  static const focusSurface = Color(0xFF1D2333);
  static const focusAccent = Color(0xFF8C98FF);

  // Semantic (restrained, accessible)
  static const success = Color(0xFF1F8A5B);
  static const warning = Color(0xFFC27A14);
  static const error = Color(0xFFC93B2B);
  static const info = Color(0xFF2D6FA8);

  // Light Neutrals (soft warm-cool paper canvas + crisp white cards)
  static const backgroundLight = Color(0xFFF6F7F9);
  static const surfaceLight = Color(0xFFFFFFFF);
  static const surfaceSubtleLight = Color(0xFFEEF0F4);
  static const borderLight = Color(0xFFE2E5EC);
  static const textPrimaryLight = Color(0xFF171A21);
  static const textSecondaryLight = Color(0xFF5F6775);

  // Dark Neutrals (deep ink-charcoal with clear surface stepping)
  static const backgroundDark = Color(0xFF0F1116);
  static const surfaceDark = Color(0xFF171A22);
  static const surfaceSubtleDark = Color(0xFF20242F);
  static const borderDark = Color(0xFF2A2F3D);
  static const textPrimaryDark = Color(0xFFECEFF4);
  static const textSecondaryDark = Color(0xFF9AA2B2);

  // Subject Identity Palette (muted, harmonious academic inks)
  static const subjectPhysics = Color(0xFF6B5CA5);
  static const subjectChemistry = Color(0xFF2E8B6E);
  static const subjectBiology = Color(0xFF3B8EA5);
  static const subjectMath = Color(0xFFC47A2C);
  static const subjectHistory = Color(0xFFB38A2A);

  static const List<Color> subjectColors = [
    subjectPhysics,
    subjectChemistry,
    subjectBiology,
    subjectMath,
    subjectHistory,
    Color(0xFF3E6FA8),
    Color(0xFFB84C4C),
    Color(0xFF4F5D75),
    Color(0xFF2D7F73),
    Color(0xFFB5603A),
  ];
}
