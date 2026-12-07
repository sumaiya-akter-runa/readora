import 'package:flutter/material.dart';

/// Every colour used in Readora, with a name.
/// Use these instead of writing Color(0xFF...) in screens.
class AppColors {
  AppColors._();

  // --- Brand ---
  static const Color primary = Color(0xFF4A3F8C);
  static const Color accent = Color(0xFF6254B3);
  static const Color onboardingAccent = Color(0xFF5A4CAB);
  static const Color purple800 = Color(0xFF4A3F8C);
  static const Color purple700 = Color(0xFF5A4CAB);
  static const Color purple400 = Color(0xFF9A8FD6);
  static const Color purple900 = Color(0xFF2E2660);

  // --- Gradient family: muted indigo-violet, easy on the eyes ---
  static const Color deepIndigo = Color(0xFF2B2455);
  static const Color violet = Color(0xFF6254B3);
  static const Color lavender = Color(0xFFB4A9EA);

  static const List<Color> brandGradient = [deepIndigo, primary, Color(0xFF7466C4)];
  static const List<Color> softGradient = [Color(0xFF7466C4), lavender];

  // --- Premium / status ---
  static const Color premiumGold = Color(0xFFF59B12);
  static const Color goldLight = Color(0xFFFFC857);
  static const List<Color> goldGradient = [premiumGold, goldLight, premiumGold];
  static const Color success = Color(0xFF4CAF7A);

  // --- Light backgrounds ---
  static const Color pageBackground = Color(0xFFF6F5FA);
  static const Color onboardingBackground = Color(0xFFF6F5FA);
  static const Color onboardingCard = Color(0xFFECE9F7); // soft lilac card behind illustrations
  static const Color cardBackground = Colors.white;
  static const Color chipBackground = Color(0xFFE8E5F4);
  static const Color subtleGrey = Color(0xFFE0E0E0);

  // --- Dark mode ---
  static const Color darkBackground = Color(0xFF121119);
  static const Color darkCard = Color(0xFF1B1A27);
  static const Color darkCard2 = Color(0xFF252436);
  static const Color darkText = Color(0xFFE8E6F2);

  // --- Reader sepia ---
  static const Color sepiaBackground = Color(0xFFF4ECD8);
  static const Color sepiaBar = Color(0xFFEADFC6);
  static const Color sepiaText = Color(0xFF433422);

  // --- Text & icons ---
  static const Color textPrimary = Color(0xFF1F2430);
  static const Color textSecondary = Color(0xFF555B6E);
  static const Color iconGrey = Color(0xFF888888);
  static const Color hintText = Color(0xFF8D8D8D);
  static const Color indicatorInactive = Color(0xFFD3D3D3);
}
