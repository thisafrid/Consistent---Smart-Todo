/// Performance Utilities
///
/// Provides helpers for performance measurement, widget rebuild tracking,
/// and optimization constants following Flutter best practices.
library;

import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Performance measurement helpers (debug mode only)
class PerformanceUtils {
  PerformanceUtils._();

  /// Time a synchronous operation and log the result
  /// 
  /// Only measures in debug mode to avoid production overhead.
  /// Example:
  /// ```dart
  /// final result = PerformanceUtils.measure('filterTasks', () => filterService.filter(tasks));
  /// ```
  static T measure<T>(String label, T Function() operation) {
    if (!kDebugMode) return operation();
    
    final stopwatch = Stopwatch()..start();
    final result = operation();
    stopwatch.stop();
    
    developer.log(
      '$label: ${stopwatch.elapsedMilliseconds}ms',
      name: 'Performance',
    );
    return result;
  }

  /// Time an async operation and log the result
  /// 
  /// Only measures in debug mode to avoid production overhead.
  /// Example:
  /// ```dart
  /// final tasks = await PerformanceUtils.measureAsync('loadTasks', () => db.getAllTasks());
  /// ```
  static Future<T> measureAsync<T>(String label, Future<T> Function() operation) async {
    if (!kDebugMode) return operation();
    
    final stopwatch = Stopwatch()..start();
    final result = await operation();
    stopwatch.stop();
    
    developer.log(
      '$label: ${stopwatch.elapsedMilliseconds}ms',
      name: 'Performance',
    );
    return result;
  }

  /// Log a performance milestone with timestamp
  static void milestone(String label) {
    if (!kDebugMode) return;
    developer.log(
      '[$label] ${DateTime.now().millisecondsSinceEpoch}',
      name: 'Performance',
    );
  }
}

/// Widget rebuild tracking mixin for debugging
/// 
/// Usage:
/// ```dart
/// class _MyWidgetState extends State<MyWidget> with RebuildTracker<MyWidget> {
///   @override
///   Widget buildImpl(BuildContext context) {
///     return Container();
///   }
/// }
/// ```
mixin RebuildTracker<T extends StatefulWidget> on State<T> {
  int _rebuildCount = 0;

  @override
  Widget build(BuildContext context) {
    if (kDebugMode) {
      _rebuildCount++;
      developer.log(
        '${T.toString()}: Build #$_rebuildCount',
        name: 'RebuildTracker',
      );
    }
    return buildImpl(context);
  }

  /// Override this instead of build() when using the mixin
  Widget buildImpl(BuildContext context);
}

/// List performance constants and recommendations
class ListPerformance {
  ListPerformance._();

  /// Recommended cache extent for list views
  /// Higher values cache more off-screen items (better scroll, more memory)
  static const double cacheExtent = 500.0;

  /// Max items before pagination or virtualization is strongly recommended
  static const int paginationThreshold = 100;

  /// Recommended stagger animation limit
  /// Items beyond this render without stagger delay for performance
  static const int staggerLimit = 12;

  /// Max stagger delay in milliseconds per item
  static const int staggerDelayMs = 50;
}

/// Animation performance constants
class AnimationPerformance {
  AnimationPerformance._();

  /// Target frame time for 60 FPS (in milliseconds)
  static const double target60FpsMs = 16.67;

  /// Target frame time for 120 FPS (in milliseconds)
  static const double target120FpsMs = 8.33;

  /// Max animation duration for responsive feel
  static const Duration maxTransitionDuration = Duration(milliseconds: 300);

  /// Recommended duration for micro-interactions
  static const Duration microInteractionDuration = Duration(milliseconds: 150);
}

/// Memory optimization helpers
class MemoryUtils {
  MemoryUtils._();

  /// Clear image cache when memory is low
  /// Call this in didChangeAppLifecycleState when paused
  static void clearImageCache() {
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    if (kDebugMode) {
      developer.log('Image cache cleared', name: 'MemoryUtils');
    }
  }

  /// Get current image cache size
  static int get imageCacheSize => 
      PaintingBinding.instance.imageCache.currentSize;

  /// Get current image cache count
  static int get imageCacheCount => 
      PaintingBinding.instance.imageCache.liveImageCount;
}

/// RepaintBoundary helper for wrapping expensive widgets
/// 
/// Use this to isolate repainting of expensive widgets:
/// ```dart
/// RepaintBoundaryWrapper(
///   child: ExpensiveWidget(),
/// )
/// ```
class RepaintBoundaryWrapper extends StatelessWidget {
  final Widget child;
  
  const RepaintBoundaryWrapper({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(child: child);
  }
}
