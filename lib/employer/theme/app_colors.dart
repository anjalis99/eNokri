import 'package:flutter/material.dart';

import '../../shared/app_screen_background.dart';

/// All app colors. Never hardcode colors in widgets — use these.
class AppColors {
  AppColors._();

  // ── Brand ──────────────────────────────────────────────
  static const Color primary = Color(0xFFFD6418); // OhoEnokri Orange
  static const Color primaryDark = Color(0xFFD94E0A);
  static const Color primaryLight = Color(0xFFFFD4B5);
  static const Color secondary = Color(0xFF095BAC); // OhoEnokri Blue
  static const Color secondaryLight = Color(0xFFCFE2F5);

  // ── Light Theme ────────────────────────────────────────
  static const Color screenBackground = appScreenBackground;
  static const Color backgroundLight = Color(0xFFFFFFFF);
  static const Color surfaceLight = Color(0xFFF9FAFB);
  static const Color cardLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF111827);
  static const Color textSecondaryLight = Color(0xFF6B7280);
  static const Color textHintLight = Color(0xFF9CA3AF);
  static const Color borderLight = Color(0xFFE5E7EB);
  static const Color dividerLight = Color(0xFFF3F4F6);
  static const Color iconLight = Color(0xFF374151);

  // ── Dark Theme ─────────────────────────────────────────
  static const Color backgroundDark = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF1E293B);
  static const Color cardDark = Color(0xFF1E293B);
  static const Color textPrimaryDark = Color(0xFFF1F5F9);
  static const Color textSecondaryDark = Color(0xFF94A3B8);
  static const Color textHintDark = Color(0xFF64748B);
  static const Color borderDark = Color(0xFF334155);
  static const Color dividerDark = Color(0xFF1E293B);
  static const Color iconDark = Color(0xFFCBD5E1);

  static final Color employerHomeBackground = Color.alphaBlend(
    secondary.withValues(alpha: 0.04),
    cardLight,
  );
  static final Color employerHomeAction = Color.alphaBlend(
    backgroundDark.withValues(alpha: 0.10),
    primaryDark,
  );

  // ── Semantics ──────────────────────────────────────────
  static const Color success = Color(0xFF16A34A);
  static const Color successLight = Color(0xFFDCFCE7);
  static const Color error = Color(0xFFDC2626);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color info = Color(0xFF2563EB);
  static const Color infoLight = Color(0xFFDBEAFE);

  // ── Status chips ───────────────────────────────────────
  // Lighter green / red so Active–Inactive chips read softer on cards.
  static const Color activeStatus = Color(0xFF4ADE80);
  static const Color activeStatusBg = Color(0xFFECFDF5);
  static const Color inactiveStatus = Color(0xFFF87171);
  static const Color inactiveStatusBg = Color(0xFFFEF2F2);
  static const Color pausedStatus = Color(0xFFD97706);
  static const Color pausedStatusBg = Color(0xFFFEF3C7);
  static const Color closedStatus = Color(0xFF6B7280);
  static const Color closedStatusBg = Color(0xFFF3F4F6);
  static const Color rejectedStatus = Color(0xFFDC2626);
  static const Color rejectedStatusBg = Color(0xFFFEE2E2);
  static const Color shortlistedStatus = Color(0xFF7C3AED);
  static const Color shortlistedStatusBg = Color(0xFFEDE9FE);
  static const Color reviewStatus = Color(0xFF2563EB);
  static const Color reviewStatusBg = Color(0xFFDBEAFE);

  // Premium candidate badge
  static const Color premiumGold = Color(0xFFB7791F);
  static const Color premiumGoldBg = Color(0xFFFFF4D6);

  // ── Auth / Splash ──────────────────────────────────────
  static const Color authGradientStart = Color(0xFFFFE7D9); // Peach

  // ── Redesign accents (reference-inspired) ──────────────
  static const Color panelPurple = Color(0xFF5C2D91);
  static const Color panelPurpleDark = Color(0xFF3D1E63);
  static const Color aboutPeach = Color(0xFFFFF5F0);

  // ── Gradients ──────────────────────────────────────────
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFF97316), Color(0xFFEA580C)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Orange → Blue brand CTA gradient
  static const LinearGradient ctaGradient = LinearGradient(
    colors: [primary, secondary],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  // Purple hero gradient (reference panel look)
  static const LinearGradient heroGradient = LinearGradient(
    colors: [panelPurple, panelPurpleDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient authBackgroundGradient = LinearGradient(
    colors: [Color(0xFFFFFCF7), screenBackground],
    stops: [0.0, 0.28],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF1E293B), Color(0xFF0F172A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ── Shadows ────────────────────────────────────────────
  static List<BoxShadow> cardShadow = [
    BoxShadow(
      color: const Color(0xFF000000).withValues(alpha: 0.06),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];

  // Softer, more diffuse shadow for the premium redesign cards
  static List<BoxShadow> cardShadowSoft = [
    BoxShadow(
      color: const Color(0xFF101828).withValues(alpha: 0.05),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
    BoxShadow(
      color: const Color(0xFF101828).withValues(alpha: 0.03),
      blurRadius: 4,
      offset: const Offset(0, 1),
    ),
  ];

  static List<BoxShadow> buttonShadow = [
    BoxShadow(
      color: primary.withValues(alpha: 0.30),
      blurRadius: 12,
      offset: const Offset(0, 4),
    ),
  ];
}
