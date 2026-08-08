import 'package:flutter/material.dart';

class AppColors {
  // Brand
  static const primary = Color(0xFF4A3AFF);
  static const primaryLight = Color(0xFF8B80F9);
  static const primaryDark = Color(0xFF3225C6);

  // Semantic
  static const success = Color(0xFF2ECC71);
  static const warning = Color(0xFFF39C12);
  static const error = Color(0xFFE74C3C);
  static const info = Color(0xFF3498DB);

  // Background / Surface
  static const backgroundLight = Color(0xFFF8F9FA);
  static const surfaceLight = Colors.white;
  static const textPrimaryLight = Color(0xFF1E1E2C);
  static const textSecondaryLight = Color(0xFF757575);

  static const backgroundDark = Color(0xFF121212);
  static const surfaceDark = Color(0xFF1E1E1E);
  static const textPrimaryDark = Color(0xFFE0E0E0);
  static const textSecondaryDark = Color(0xFFAAAAAA);

  // Subject Palette
  static const subjectPhysics = Color(0xFF9B59B6);
  static const subjectChemistry = Color(0xFF2ECC71);
  static const subjectBiology = Color(0xFF1ABC9C);
  static const subjectMath = Color(0xFFE67E22);
  static const subjectHistory = Color(0xFFF1C40F);
  
  static const List<Color> subjectColors = [
    subjectPhysics,
    subjectChemistry,
    subjectBiology,
    subjectMath,
    subjectHistory,
    Color(0xFF3498DB),
    Color(0xFFE74C3C),
    Color(0xFF34495E),
    Color(0xFF16A085),
    Color(0xFFD35400),
  ];
}
