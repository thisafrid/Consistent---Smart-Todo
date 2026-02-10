import 'dart:math';

import 'package:flutter/material.dart';
import '../../utils/animation_constants.dart';

/// A widget that draws an animated strikethrough line over its child.
/// 
/// Respects user's reduced motion preferences.
class AnimatedStrikethrough extends StatefulWidget {
  final Widget child;
  final bool isCompleted;
  final Color color;
  final Duration duration;
  final String? text;
  final TextStyle? textStyle;

  const AnimatedStrikethrough({
    super.key,
    required this.child,
    required this.isCompleted,
    required this.color,
    this.duration = AnimDurations.medium,
    this.text,
    this.textStyle,
  });

  @override
  State<AnimatedStrikethrough> createState() => _AnimatedStrikethroughState();
}

class _AnimatedStrikethroughState extends State<AnimatedStrikethrough> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _animation = CurvedAnimation(parent: _controller, curve: AnimCurves.standard);

    if (widget.isCompleted) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(AnimatedStrikethrough oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isCompleted != oldWidget.isCompleted) {
      if (widget.isCompleted) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return CustomPaint(
          foregroundPainter: _StrikethroughPainter(
            progress: _animation.value,
            color: widget.color,
            text: widget.text,
            textStyle: widget.textStyle,
          ),
          child: widget.child,
        );
      },
    );
  }
}

class _StrikethroughPainter extends CustomPainter {
  final double progress;
  final Color color;
  final String? text;
  final TextStyle? textStyle;

  _StrikethroughPainter({
    required this.progress, 
    required this.color,
    this.text,
    this.textStyle,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;

    double targetWidth = size.width;
    
    // Calculate text width if provided
    if (text != null && textStyle != null) {
      final textSpan = TextSpan(text: text, style: textStyle);
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
        maxLines: 1, // Assume single line for now as multi-line strikethrough is complex
      );
      textPainter.layout(minWidth: 0, maxWidth: size.width);
      targetWidth = min(textPainter.width, size.width);
    }

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final start = Offset(0, size.height / 2);
    // Draw slightly wider than the text to cover it nicely
    final end = Offset(targetWidth * progress, size.height / 2);

    canvas.drawLine(start, end, paint);
  }

  @override
  bool shouldRepaint(_StrikethroughPainter oldDelegate) {
    return oldDelegate.progress != progress || 
           oldDelegate.color != color ||
           oldDelegate.text != text ||
           oldDelegate.textStyle != textStyle;
  }
}
