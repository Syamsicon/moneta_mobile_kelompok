import 'package:flutter/material.dart';

class AppColors {
  // Hi-Fi · Emerald & Slate (Light mode)
  // Backgrounds & Surfaces
  static const Color bgHeader = Color(0xFF0F172A);
  static const Color bgCanvas = Color(0xFFF8FAFC);
  static const Color bgSurface = Color(0xFFFFFFFF);
  static const Color bgSubtle = Color(0xFFECFDF5);
  static const Color bgSectionBar = Color(0xFFF1F5F9);
  static const Color bgInput = Color(0xFFFFFFFF);
  static const Color bgScrim = Color(0x730F172A); // 45% alpha

  // Borders
  static const Color borderDefault = Color(0xFFE2E8F0);
  static const Color borderAccent = Color(0xFFA7F3D0);
  static const Color borderInput = Color(0xFFCBD5E1);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textPlaceholder = Color(0xFF64748B);

  // Brand & Navigation
  static const Color brandPrimary = Color(0xFF047857);
  static const Color brandOnPrimary = Color(0xFFFFFFFF);
  static const Color navInactiveText = Color(0xFFCBD5E1);
  static const Color navInactiveBorder = Color(0xFF334155);

  // Semantic & Progress
  static const Color expense = Color(0xFFBE123C);
  static const Color expenseSubtle = Color(0xFFFFF1F2);
  static const Color trackBar = Color(0xFFCBD5E1);

  // Charts
  static const Color chartKebutuhan = Color(0xFF0F172A);
  static const Color chartKeinginan = Color(0xFF059669);
  static const Color chartTabungan = Color(0xFF38BDF8);
  static const Color chartMakan = Color(0xFF059669);
  static const Color chartTransport = Color(0xFF0284C7);
  static const Color chartLangganan = Color(0xFFF59E0B);
  static const Color chartLain = Color(0xFF94A3B8);

  // Hero Saldo Card
  static const Color heroBg = Color(0xFF047857);
  static const Color heroBorder = Color(0xFF065F46);
  static const Color heroStrip = Color(0xFF065F46);
  static const Color heroPillStroke = Color(0xFF10B981);
  static const Color heroText = Color(0xFFFFFFFF);
  static const Color heroMuted = Color(0xFFD1FAE5);
  static const Color heroIn = Color(0xFF6EE7B7);
  static const Color heroOut = Color(0xFFFDA4AF);

  // Backwards-compatible aliases
  static const Color background = bgCanvas;
  static const Color surface = bgSurface;
  static const Color primary = brandPrimary;
  static const Color textSecondary = textMuted;
  static const Color border = borderDefault;
  static const Color error = expense;
  static const Color backgroundDark = bgHeader;
  static const Color sheetWhite = bgSurface;
  static const Color grey = textMuted;
  static const Color divider = borderDefault;
  static const Color darkCharcoal = chartKebutuhan;
}
