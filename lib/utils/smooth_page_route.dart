/// Smooth Page Route
/// 
/// Professional page transitions following Material Design 3 2025 guidelines.
/// Provides iOS-style slide transitions with parallax for premium feel.
/// Optimized for 60 FPS and 120 FPS displays.
library;

import 'package:flutter/material.dart';
import 'animation_config.dart';

/// Custom page route with iOS-style slide transition
/// 
/// Features:
/// - Slide from right with Material Design 3 easing curves
/// - Subtle parallax effect on exit screen (-0.3 offset)
/// - Synchronized fade for smoothness
/// - RepaintBoundary for performance isolation
/// - Standardized 300ms duration
/// - Optimized for 60/120 FPS with proper curve selection
class SmoothPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  
  SmoothPageRoute({
    required this.page,
    super.fullscreenDialog = false,
    super.settings,
  }) : super(
    transitionDuration: AnimationConfig.pageTransitionDuration,
    reverseTransitionDuration: AnimationConfig.pageTransitionDuration,
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Primary animation: slide in from right
      final slideIn = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: AnimationConfig.pageInCurve,
        reverseCurve: AnimationConfig.pageOutCurve,
      ));
      
      // Secondary animation: slight parallax shift left
      final slideOut = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.3, 0.0),
      ).animate(CurvedAnimation(
        parent: secondaryAnimation,
        curve: AnimationConfig.pageOutCurve,
        reverseCurve: AnimationConfig.pageInCurve,
      ));
      
      // Fade for smoothness - slightly faster than slide
      final fade = Tween<double>(
        begin: 0.0,
        end: 1.0,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ));
      
      // Use RepaintBoundary to isolate page repaints for better performance
      return RepaintBoundary(
        child: SlideTransition(
          position: slideOut,
          child: SlideTransition(
            position: slideIn,
            child: FadeTransition(
              opacity: fade,
              child: child,
            ),
          ),
        ),
      );
    },
  );
  
  @override
  bool get opaque => true;

  @override
  bool get barrierDismissible => false;
  
  @override
  Color? get barrierColor => null;
  
  @override
  String? get barrierLabel => null;
  
  @override
  bool get maintainState => true;
}

/// Fade-only page route for modal dialogs
class FadePageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  
  FadePageRoute({
    required this.page,
    super.settings,
  }) : super(
    transitionDuration: AnimationConfig.dialogDuration,
    reverseTransitionDuration: AnimationConfig.dialogDuration,
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: AnimationConfig.defaultCurve,
        ),
        child: child,
      );
    },
  );
  
  @override
  bool get opaque => false;
  
  @override
  bool get barrierDismissible => true;
  
  @override
  Color? get barrierColor => Colors.black54;
  
  @override
  String? get barrierLabel => 'Dismiss';
  
  @override
  bool get maintainState => true;
}

/// Slide-up page route for full-screen dialogs (like task details)
class SlideUpPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;
  
  SlideUpPageRoute({
    required this.page,
    super.settings,
  }) : super(
    transitionDuration: AnimationConfig.sheetDuration,
    reverseTransitionDuration: AnimationConfig.sheetDuration,
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final slide = Tween<Offset>(
        begin: const Offset(0.0, 1.0),
        end: Offset.zero,
      ).animate(CurvedAnimation(
        parent: animation,
        curve: AnimationConfig.sheetCurve,
        reverseCurve: AnimationConfig.sheetCurve,
      ));
      
      return SlideTransition(
        position: slide,
        child: child,
      );
    },
  );
  
  @override
  bool get opaque => true;
  
  @override
  bool get barrierDismissible => false;
  
  @override
  Color? get barrierColor => null;
  
  @override
  String? get barrierLabel => null;
  
  @override
  bool get maintainState => true;
}

