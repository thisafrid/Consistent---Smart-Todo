/// Quick Add Design System
///
/// Provides consistent colors, typography, spacing, and
/// animated styles for the Quick Add bottom sheet.
library;

import 'package:flutter/material.dart';

/// Color palette for Quick Add
class QuickAddColors {
  QuickAddColors._();

  // Primary colors
  static const primary = Color(0xFF6366F1); // Indigo-500
  static const primaryLight = Color(0xFF818CF8); // Indigo-400
  static const primaryDark = Color(0xFF4F46E5); // Indigo-600

  // Accent colors
  static const success = Color(0xFF10B981); // Emerald-500
  static const warning = Color(0xFFF59E0B); // Amber-500
  static const error = Color(0xFFEF4444); // Red-500
  static const info = Color(0xFF3B82F6); // Blue-500

  // Recording/voice
  static const recording = Color(0xFFEF4444); // Red-500
  static const recordingLight = Color(0xFFFCA5A5); // Red-300

  // Priority colors
  static const priorityUrgent = Color(0xFFDC2626); // Red-600
  static const priorityHigh = Color(0xFFF97316); // Orange-500
  static const priorityMedium = Color(0xFF3B82F6); // Blue-500
  static const priorityLow = Color(0xFF6B7280); // Gray-500

  // Confidence colors
  static const confidenceHigh = Color(0xFF10B981); // Emerald-500
  static const confidenceMedium = Color(0xFFF59E0B); // Amber-500
  static const confidenceLow = Color(0xFFEF4444); // Red-500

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
}

/// Typography for Quick Add
class QuickAddTypography {
  QuickAddTypography._();

  // Heading styles
  static const title = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
  );

  static const subtitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.3,
  );

  // Input styles
  static const inputText = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.normal,
    height: 1.5,
  );

  static const inputHint = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.normal,
    height: 1.5,
  );

  // Parse result styles
  static const parseTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
  );

  static const parseValue = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const parseLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.5,
  );

  // Button styles
  static const buttonPrimary = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.3,
  );

  static const buttonSecondary = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.2,
  );

  // Status styles
  static const statusText = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );

  static const errorText = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );
}

/// Spacing constants
class QuickAddSpacing {
  QuickAddSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  // Sheet padding
  static const sheetPadding = EdgeInsets.fromLTRB(lg, md, lg, lg);

  // Input padding
  static const inputPadding = EdgeInsets.symmetric(horizontal: md, vertical: lg);

  // Parse display padding
  static const parsePadding = EdgeInsets.all(md);

  // Button padding
  static const buttonPadding = EdgeInsets.symmetric(horizontal: xxl, vertical: md);
}

/// Border radius constants
class QuickAddRadius {
  QuickAddRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double full = 100;

  static const sheetRadius = BorderRadius.vertical(top: Radius.circular(xl));
  static const inputRadius = BorderRadius.all(Radius.circular(md));
  static const buttonRadius = BorderRadius.all(Radius.circular(md));
  static const tagRadius = BorderRadius.all(Radius.circular(sm));
}

/// Animation durations
class QuickAddDurations {
  QuickAddDurations._();

  static const instant = Duration(milliseconds: 50);
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);

  // Specific animations
  static const sheetOpen = Duration(milliseconds: 300);
  static const parseResult = Duration(milliseconds: 200);
  static const saveSuccess = Duration(milliseconds: 300);
  static const pulseAnimation = Duration(milliseconds: 1000);
}

/// Common shadows
class QuickAddShadows {
  QuickAddShadows._();

  static const small = [
    BoxShadow(
      color: Color(0x0D000000),
      blurRadius: 4,
      offset: Offset(0, 2),
    ),
  ];

  static const medium = [
    BoxShadow(
      color: Color(0x1A000000),
      blurRadius: 8,
      offset: Offset(0, 4),
    ),
  ];

  static const large = [
    BoxShadow(
      color: Color(0x26000000),
      blurRadius: 16,
      offset: Offset(0, 8),
    ),
  ];
}

/// Quick Add Theme Extension
extension QuickAddTheme on ThemeData {
  bool get isDark => brightness == Brightness.dark;

  Color get quickAddPrimary => QuickAddColors.primary;
  Color get quickAddSurface =>
      isDark ? QuickAddColors.surfaceDark : QuickAddColors.surfaceLight;
  Color get quickAddBackground =>
      isDark ? QuickAddColors.backgroundDark : QuickAddColors.backgroundLight;
  Color get quickAddTextPrimary =>
      isDark ? QuickAddColors.textPrimaryDark : QuickAddColors.textPrimaryLight;
  Color get quickAddTextSecondary =>
      isDark ? QuickAddColors.textSecondaryDark : QuickAddColors.textSecondaryLight;
  Color get quickAddBorder =>
      isDark ? QuickAddColors.borderDark : QuickAddColors.borderLight;
}
