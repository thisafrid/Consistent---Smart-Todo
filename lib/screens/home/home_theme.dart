/// Home Screen Design System
///
/// Provides consistent colors, typography, spacing, and
/// animated styles for the Home screen and related components.
library;

import 'package:flutter/material.dart';

/// Color palette for Home Screen
class HomeColors {
  HomeColors._();

  // Primary colors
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
  static const priorityMedium = Color(0xFF3B82F6); // Blue-500
  static const priorityLow = Color(0xFF6B7280); // Gray-500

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

/// Typography for Home Screen
class HomeTypography {
  HomeTypography._();

  // App bar title
  static const appBarTitle = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.5,
  );

  // Section title
  static const sectionTitle = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );

  // Task title
  static const taskTitle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.2,
    height: 1.3,
  );

  // Task subtitle
  static const taskSubtitle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
  );

  // Badge text
  static const badgeText = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.5,
  );

  // Tag text
  static const tagText = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
  );
}

/// Spacing constants
class HomeSpacing {
  HomeSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  // Screen padding
  static const screenPadding = EdgeInsets.symmetric(horizontal: lg);

  // Section padding
  static const sectionPadding = EdgeInsets.fromLTRB(lg, lg, lg, sm);

  // Task item padding
  static const taskItemPadding = EdgeInsets.symmetric(horizontal: lg, vertical: md);
}

/// Border radius constants
class HomeRadius {
  HomeRadius._();

  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double full = 100;

  static const taskItem = BorderRadius.all(Radius.circular(md));
  static const badge = BorderRadius.all(Radius.circular(sm));
  static const card = BorderRadius.all(Radius.circular(lg));
}

/// Animation durations
class HomeDurations {
  HomeDurations._();

  static const instant = Duration(milliseconds: 50);
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
}

/// Common shadows
class HomeShadows {
  HomeShadows._();

  static List<BoxShadow> card(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return [
      BoxShadow(
        color: isDark
            ? Colors.black.withOpacity(0.3)
            : Colors.black.withOpacity(0.05),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ];
  }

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

/// Home Theme Extension
extension HomeTheme on ThemeData {
  bool get isDark => brightness == Brightness.dark;

  Color get homePrimary => HomeColors.primary;
  Color get homeSurface =>
      isDark ? HomeColors.surfaceDark : HomeColors.surfaceLight;
  Color get homeBackground =>
      isDark ? HomeColors.backgroundDark : HomeColors.backgroundLight;
  Color get homeTextPrimary =>
      isDark ? HomeColors.textPrimaryDark : HomeColors.textPrimaryLight;
  Color get homeTextSecondary =>
      isDark ? HomeColors.textSecondaryDark : HomeColors.textSecondaryLight;
  Color get homeBorder =>
      isDark ? HomeColors.borderDark : HomeColors.borderLight;
}
