import 'package:flutter/material.dart';
import '../../utils/animation_constants.dart';

/// A wrapper widget that animates its child when inserted into the tree.
/// 
/// Animations:
/// - Slide: From top offset to 0.
/// - Fade: 0.0 to 1.0.
/// - Scale: 0.95 to 1.0.
/// 
/// Respects user's reduced motion preferences.
class AppearingTaskWidget extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;
  final bool isEnabled;

  const AppearingTaskWidget({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = AnimDurations.staggerDelay,
    this.isEnabled = true,
  });

  @override
  State<AppearingTaskWidget> createState() => _AppearingTaskWidgetState();
}

class _AppearingTaskWidgetState extends State<AppearingTaskWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AnimDurations.medium,
    );

    _fadeAnimation = CurvedAnimation(parent: _controller, curve: AnimCurves.appear);
    
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: AnimCurves.spring,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.95,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: AnimCurves.spring,
    ));

    if (widget.isEnabled) {
      // Stagger first ~12 items, rest appear quickly
      final effectiveIndex = widget.index < 12 ? widget.index : 2;
      final delay = effectiveIndex * widget.delay.inMilliseconds;
      
      Future.delayed(Duration(milliseconds: delay), () {
        if (mounted) {
          _controller.forward();
        }
      });
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect reduced motion preference
    if (!widget.isEnabled || ReducedMotion.shouldReduce(context)) {
      return widget.child;
    }

    // RepaintBoundary isolates animation repaints for smoother performance
    return RepaintBoundary(
      child: FadeTransition(
        opacity: _fadeAnimation,
        child: SlideTransition(
          position: _slideAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: widget.child,
          ),
        ),
      ),
    );
  }
}
