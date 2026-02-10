import 'package:flutter/material.dart';

/// Calendar styling constants following the app's design system
class CalendarColors {
  // Primary colors
  static const Color primary = Color(0xFF6366F1);
  static const Color primaryLight = Color(0xFF818CF8);
  
  // Today highlighting
  static Color today(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? primary.withValues(alpha: 0.3) 
      : primary.withValues(alpha: 0.15);
      
  static Color todayBorder(BuildContext context) => primary;
  
  // Selected date
  static Color selected(BuildContext context) => primary;
  static const Color selectedText = Colors.white;
  
  // Weekend colors
  static Color weekend(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? Colors.grey.shade600 
      : Colors.grey.shade400;
  
  // Background
  static Color background(BuildContext context) => 
    Theme.of(context).scaffoldBackgroundColor;
    
  static Color surface(BuildContext context) => 
    Theme.of(context).colorScheme.surface;
    
  // Text colors
  static Color textPrimary(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? Colors.white 
      : Colors.black;
      
  static Color textSecondary(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? Colors.grey.shade400 
      : Colors.grey.shade600;
      
  static Color textMuted(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? Colors.grey.shade600 
      : Colors.grey.shade400;
      
  // Calendar cell colors
  static Color outsideMonth(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? Colors.grey.shade800 
      : Colors.grey.shade300;
      
  // Priority indicator colors (matching Task.priorityColor)
  static const Color priorityUrgent = Color(0xFFE53935);
  static const Color priorityHigh = Color(0xFFE53935);
  static const Color priorityMedium = Color(0xFFF97316);
  static const Color priorityLow = Color(0xFF9E9E9E);
  static const Color priorityNone = Color(0xFF9E9E9E);
  
  // Timeline colors (for week/day view)
  static Color timelineGrid(BuildContext context) => 
    Theme.of(context).brightness == Brightness.dark 
      ? Colors.grey.shade800 
      : Colors.grey.shade200;
      
  static Color currentTimeLine = const Color(0xFFE53935);
}

class CalendarTypography {
  static const TextStyle monthHeader = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.5,
  );
  
  static const TextStyle weekdayLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.5,
  );
  
  static const TextStyle dayNumber = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );
  
  static const TextStyle todayNumber = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
  );
  
  static const TextStyle timeLabel = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w400,
  );
  
  static const TextStyle taskChipTitle = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.2,
  );
  
  static const TextStyle taskCount = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
  );
  
  static const TextStyle viewSwitchLabel = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );
}

class CalendarSpacing {
  static const double xs = 2;
  static const double sm = 4;
  static const double md = 8;
  static const double lg = 12;
  static const double xl = 16;
  static const double xxl = 24;
  
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(horizontal: 16);
  static const EdgeInsets cellPadding = EdgeInsets.all(4);
  static const EdgeInsets taskChipPadding = EdgeInsets.symmetric(horizontal: 6, vertical: 3);
}

class CalendarSizing {
  // Day cell sizes
  static const double dayCellMinHeight = 80;
  static const double taskIndicatorDot = 6;
  static const double taskIndicatorSpacing = 2;
  static const int maxVisibleDots = 4;
  
  // Week/Day view
  static const double hourRowHeight = 60;
  static const double timeColumnWidth = 50;
  static const double taskChipHeight = 24;
  static const double dayHeaderHeight = 48;
  
  // General
  static const double borderRadius = 8;
  static const double smallBorderRadius = 4;
  static const double iconSize = 20;
  static const double todayIndicatorSize = 28;
}

class CalendarDurations {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration viewSwitch = Duration(milliseconds: 300);
}
