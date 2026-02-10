/// Filter Screen Design System
///
/// Provides consistent colors, typography, spacing, and
/// styles for the Filter screen, matching QuickAdd aesthetic.
library;

import 'package:flutter/material.dart';

/// Color palette for Filter Screen
class FilterColors {
  FilterColors._();

  // Primary colors (matching QuickAdd)
  static const primary = Color(0xFF6366F1); // Indigo-500
  static const primaryLight = Color(0xFF818CF8); // Indigo-400
  static const primaryDark = Color(0xFF4F46E5); // Indigo-600

  // Accent colors
  static const success = Color(0xFF10B981); // Emerald-500
  static const warning = Color(0xFFF59E0B); // Amber-500
  static const error = Color(0xFFEF4444); // Red-500
  static const info = Color(0xFF3B82F6); // Blue-500

  // Priority colors
  static const priorityUrgent = Color(0xFFDC2626); // Red-600
  static const priorityHigh = Color(0xFFF97316); // Orange-500

  // Neutral (light mode)
  static const surfaceLight = Color(0xFFFAFAFA);
  static const backgroundLight = Color(0xFFFFFFFF);
  static const textPrimaryLight = Color(0xFF1F2937);
  static const textSecondaryLight = Color(0xFF6B7280);
  static const borderLight = Color(0xFFE5E7EB);

  // Neutral (dark mode)
  static const surfaceDark = Color(0xFF1F2937);
  static const backgroundDark = Color(0xFF111827);
  static const textPrimaryDark = Color(0xFFF9FAFB);
  static const textSecondaryDark = Color(0xFF9CA3AF);
  static const borderDark = Color(0xFF374151);

  /// Get color based on brightness
  static Color surface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? surfaceDark
          : surfaceLight;

  static Color background(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? backgroundDark
          : backgroundLight;

  static Color textPrimary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textPrimaryDark
          : textPrimaryLight;

  static Color textSecondary(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? textSecondaryDark
          : textSecondaryLight;

  static Color border(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? borderDark
          : borderLight;

  /// Selected option background
  static Color selectedBackground(BuildContext context) =>
      primary.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.2 : 0.1);

  /// Unselected option background
  static Color unselectedBackground(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.grey.shade100;
}

/// Typography for Filter Screen
class FilterTypography {
  FilterTypography._();

  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
  );

  static const sectionHeader = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  static const optionLabel = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
  );

  static const optionLabelSelected = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const buttonPrimary = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const resetButton = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );
}

/// Spacing constants
class FilterSpacing {
  FilterSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  static const screenPadding = EdgeInsets.symmetric(horizontal: xl);
  static const sectionPadding = EdgeInsets.only(top: xxl, bottom: md);
  static const optionPadding = EdgeInsets.symmetric(horizontal: lg, vertical: lg);
}

/// Border radius constants
class FilterRadius {
  FilterRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;

  static const optionRadius = BorderRadius.all(Radius.circular(md));
  static const buttonRadius = BorderRadius.all(Radius.circular(md));
}

/// Animation durations
class FilterDurations {
  FilterDurations._();

  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
}
