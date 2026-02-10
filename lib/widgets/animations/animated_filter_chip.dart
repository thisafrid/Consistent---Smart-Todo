import 'package:flutter/material.dart';
import '../../utils/animation_constants.dart';

/// A filter chip with a scale pulse animation when tapped.
/// 
/// Uses implicit AnimatedScale for simpler lifecycle management.
/// Respects user's reduced motion preferences.
class AnimatedFilterChip extends StatefulWidget {
  final String label;
  final VoidCallback? onDeleted;
  final VoidCallback? onPressed;
  final Widget? avatar;
  final Color? backgroundColor;
  final TextStyle? labelStyle;

  const AnimatedFilterChip({
    super.key,
    required this.label,
    this.onDeleted,
    this.onPressed,
    this.avatar,
    this.backgroundColor,
    this.labelStyle,
  });

  @override
  State<AnimatedFilterChip> createState() => _AnimatedFilterChipState();
}

class _AnimatedFilterChipState extends State<AnimatedFilterChip> {
  bool _isPressed = false;

  void _onTapDown(TapDownDetails details) {
    setState(() => _isPressed = true);
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
    widget.onPressed?.call();
  }

  void _onTapCancel() {
    setState(() => _isPressed = false);
  }

  void _onDelete() {
    widget.onDeleted?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = ReducedMotion.shouldReduce(context);

    Widget chip = Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTapDown: _onTapDown,
        onTapUp: _onTapUp,
        onTapCancel: _onTapCancel,
        child: InputChip(
          avatar: widget.avatar,
          label: Text(
            widget.label,
            style: widget.labelStyle,
          ),
          onDeleted: widget.onDeleted != null ? _onDelete : null,
          onPressed: widget.onPressed ?? () {},
          backgroundColor: widget.backgroundColor ?? Theme.of(context).colorScheme.surfaceContainerHighest,
          deleteIcon: widget.onDeleted != null ? const Icon(Icons.close, size: 16) : null,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      ),
    );

    if (reduceMotion) {
      return chip;
    }

    return AnimatedScale(
      scale: _isPressed ? 1.05 : 1.0,
      duration: AnimDurations.fast,
      curve: AnimCurves.standard,
      child: chip,
    );
  }
}
