import 'package:flutter/material.dart';
import '../../utils/animation_constants.dart';

/// A Floating Action Button that animates on press and action.
///
/// Animations:
/// - Scale: Shrinks to 0.9x on press, bounces back on release.
/// - Elevation: Increases on press.
/// 
/// Uses implicit animations for simpler lifecycle.
/// Respects user's reduced motion preferences.
class AnimatedFloatingActionButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final Widget? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final String? tooltip;

  const AnimatedFloatingActionButton({
    super.key,
    this.onPressed,
    this.onLongPress,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.tooltip,
  });

  @override
  State<AnimatedFloatingActionButton> createState() => _AnimatedFloatingActionButtonState();
}

class _AnimatedFloatingActionButtonState extends State<AnimatedFloatingActionButton> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = ReducedMotion.shouldReduce(context);

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _isPressed ? 0.9 : 1.0,
        duration: reduceMotion ? Duration.zero : AnimDurations.instant,
        curve: AnimCurves.appear,
        child: FloatingActionButton(
          onPressed: widget.onPressed,
          backgroundColor: widget.backgroundColor,
          foregroundColor: widget.foregroundColor,
          elevation: _isPressed ? 12 : 6,
          tooltip: widget.tooltip,
          child: widget.icon,
        ),
      ),
    );
  }
}

