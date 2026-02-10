import 'package:flutter/material.dart';

/// Centralized configuration for app animations to ensure consistency.
class AnimationConfig {
  // Durations
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration medium = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 400);
  static const Duration verySlow = Duration(milliseconds: 600);

  // Standard durations for specific components (Material Design 3 2025)
  static const Duration sheetDuration = Duration(milliseconds: 300); // Optimized for 60 FPS
  static const Duration pageTransitionDuration = Duration(milliseconds: 300);
  static const Duration dialogDuration = Duration(milliseconds: 250);
  static const Duration popupMenuDuration = Duration(milliseconds: 200);
  static const Duration microInteractionDuration = Duration(milliseconds: 150);

  // Curves
  static const Curve defaultCurve = Curves.easeOut;
  static const Curve standardDecelerate = Curves.easeOutCubic; // Google recommended for incoming
  static const Curve standardAccelerate = Curves.easeInCubic; // Google recommended for outgoing
  static const Curve emphasized = Curves.easeInOutCubic;
  
  // Specific curves
  static const Curve sheetCurve = Curves.easeOutCubic;
  static const Curve pageInCurve = Curves.easeOutCubic;
  static const Curve pageOutCurve = Curves.easeInCubic;
  static const Curve bounce = Curves.elasticOut;
}
