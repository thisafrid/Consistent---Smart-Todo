import 'package:flutter/material.dart';
import '../../utils/animation_constants.dart';

/// An animated badge that bounces when it appears or when its count changes.
/// 
/// Uses TweenAnimationBuilder for simpler lifecycle (no controller disposal needed).
/// Respects reduced motion preferences.
class AnimatedBadge extends StatelessWidget {
  final int count;
  final Color? backgroundColor;
  final Color? textColor;
  final double size;

  const AnimatedBadge({
    super.key,
    required this.count,
    this.backgroundColor,
    this.textColor,
    this.size = 20,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) {
      return const SizedBox.shrink();
    }

    final reduceMotion = ReducedMotion.shouldReduce(context);

    Widget badge = Container(
      padding: const EdgeInsets.all(4),
      constraints: BoxConstraints(
        minWidth: size,
        minHeight: size,
      ),
      decoration: BoxDecoration(
        color: backgroundColor ?? Theme.of(context).colorScheme.error,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: AnimatedSwitcher(
          duration: reduceMotion ? Duration.zero : AnimDurations.fast,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: child,
          ),
          child: Text(
            '$count',
            key: ValueKey<int>(count),
            style: TextStyle(
              color: textColor ?? Colors.white,
              fontSize: size * 0.5,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );

    if (reduceMotion) {
      return badge;
    }

    // Use TweenAnimationBuilder for bounce effect on count change
    return TweenAnimationBuilder<double>(
      key: ValueKey<int>(count), // Restart animation when count changes
      tween: Tween(begin: 1.3, end: 1.0),
      duration: AnimDurations.fast,
      curve: AnimCurves.bounce,
      builder: (context, scale, child) {
        return Transform.scale(
          scale: scale,
          child: child,
        );
      },
      child: badge,
    );
  }
}

