import 'package:flutter/material.dart';

/// Souq Live Design System — Color Tokens
///
/// Palette extracted directly from the official Souq Live logo:
///   • Midnight Navy Blue (`#0F203C`): Core brand structure, titles, roofs & icons
///   • Vibrant Warm Orange (`#F57C00`): Accent arch, wifi signals, action buttons
///   • Clean Off-White / Charcoal: Modern high-contrast readable surfaces
class AppColors {
  AppColors._();

  // ── Primary Brand (Midnight Navy Blue) ──
  static const Color primary = Color(0xFF0F203C);
  static const Color primaryDark = Color(0xFF0A1528);
  static const Color primaryLight = Color(0xFF1E3A5F);
  static const Color primarySurface = Color(0xFFE8EEF5);

  // ── Accent Brand (Vibrant Warm Orange) ──
  static const Color accent = Color(0xFFF57C00);
  static const Color accentDark = Color(0xFFE65100);
  static const Color accentLight = Color(0xFFFFF3E0);

  // ── Backgrounds & Surfaces (Light) ──
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFECEFF1);

  // ── Semantic Colors ──
  static const Color success = Color(0xFF2E7D32);
  static const Color successLight = Color(0xFFE8F5E9);
  static const Color warning = Color(0xFFF57C00);
  static const Color warningLight = Color(0xFFFFF3E0);
  static const Color error = Color(0xFFD32F2F);
  static const Color errorLight = Color(0xFFFFEBEE);
  static const Color info = Color(0xFF0288D1);
  static const Color infoLight = Color(0xFFE1F5FE);

  // ── Dark Theme (Sleek Deep Navy) ──
  static const Color darkBackground = Color(0xFF0A121E);
  static const Color darkSurface = Color(0xFF132033);
  static const Color darkSurfaceVariant = Color(0xFF1C2C45);
  static const Color darkCard = Color(0xFF18283E);

  // ── Text Tokens ──
  static const Color textPrimary = Color(0xFF0F203C);
  static const Color textSecondary = Color(0xFF546E7A);
  static const Color textTertiary = Color(0xFF78909C);
  static const Color textOnPrimary = Color(0xFFFFFFFF);
  static const Color textOnAccent = Color(0xFFFFFFFF);
  static const Color textOnDark = Color(0xFFECEFF1);
  static const Color textOnDarkSecondary = Color(0xFFB0BEC5);

  // ── Dividers & Borders ──
  static const Color divider = Color(0xFFCFD8DC);
  static const Color shadow = Color(0x1A0F203C);
  static const Color darkDivider = Color(0xFF263852);

  // ── Flavor Accents ──
  static const Color warehouseAccent = Color(0xFF0F203C);
  static const Color cashierAccent = Color(0xFFF57C00);
  static const Color ownerAccent = Color(0xFF0288D1);
}
