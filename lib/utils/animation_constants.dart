import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Central animation constants following Material Motion principles.
/// 
/// Durations:
/// - Fast: 100-150ms (buttons, checkboxes)
/// - Medium: 200-300ms (chips, badges, items)
/// - Slow: 400-600ms (sheets, major transitions)
/// 
/// Curves:
/// - Appear: easeOut (things appearing)
/// - Disappear: easeIn (things leaving)
/// - Move: easeInOut (position changes)
/// - Bounce: For playful but sparingly
class AnimDurations {
  AnimDurations._();

  /// Very fast: 100ms (instant feedback like buttons)
  static const Duration instant = Duration(milliseconds: 100);

  /// Fast: 150ms (checkboxes, small toggle)
  static const Duration fast = Duration(milliseconds: 150);

  /// Medium: 300ms (standard transitions, chips, items)
  static const Duration medium = Duration(milliseconds: 300);

  /// Slow: 450ms (sheets, major screen changes)
  static const Duration slow = Duration(milliseconds: 450);

  /// Emphasis: 600ms (max allowed, special transitions)
  static const Duration emphasis = Duration(milliseconds: 600);

  /// Stagger delay between list items
  static const Duration staggerDelay = Duration(milliseconds: 50);
}

class AnimCurves {
  AnimCurves._();

  /// Standard motion for most transitions
  static const Curve standard = Curves.easeInOut;

  /// For elements appearing on screen
  static const Curve appear = Curves.easeOut;

  /// For elements leaving the screen
  static const Curve disappear = Curves.easeIn;

  /// For position/movement changes
  static const Curve move = Curves.easeInOutCubic;

  /// Playful bounce (use sparingly)
  static const Curve bounce = Curves.elasticOut;

  /// Spring-like natural motion
  static const Curve spring = Curves.easeOutBack;

  /// Decelerate for sheets sliding up
  static const Curve sheetEntry = Curves.decelerate;
}

/// Checks if user prefers reduced motion.
/// 
/// When true, animations should be:
/// - Disabled or instant (Duration.zero)
/// - Simplified to fade only
/// - Non-disruptive
class ReducedMotion {
  ReducedMotion._();

  /// Returns true if user has requested reduced motion in system settings.
  static bool shouldReduce(BuildContext context) {
    return MediaQuery.of(context).disableAnimations;
  }

  /// Returns the appropriate duration based on reduced motion preference.
  /// If reduced motion is on, returns [Duration.zero] or a minimal duration.
  static Duration duration(BuildContext context, Duration normal) {
    if (shouldReduce(context)) {
      return Duration.zero;
    }
    return normal;
  }

  /// Returns a simplified curve (linear) if reduced motion is on.
  static Curve curve(BuildContext context, Curve normal) {
    if (shouldReduce(context)) {
      return Curves.linear;
    }
    return normal;
  }
}
