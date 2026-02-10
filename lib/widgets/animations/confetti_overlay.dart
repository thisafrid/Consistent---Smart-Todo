import 'dart:math';
import 'package:flutter/material.dart';
import '../../utils/animation_constants.dart';

/// A celebration overlay that shows confetti particles.
/// 
/// Used for success feedback on important actions like project creation.
class ConfettiOverlay extends StatefulWidget {
  final VoidCallback? onComplete;
  final int particleCount;

  const ConfettiOverlay({
    super.key,
    this.onComplete,
    this.particleCount = 30,
  });

  @override
  State<ConfettiOverlay> createState() => _ConfettiOverlayState();

  /// Shows a confetti celebration overlay.
  static void show(BuildContext context) {
    if (ReducedMotion.shouldReduce(context)) {
      // Skip animation entirely for reduced motion
      return;
    }

    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    
    entry = OverlayEntry(
      builder: (context) => ConfettiOverlay(
        onComplete: () => entry.remove(),
      ),
    );

    overlay.insert(entry);
  }
}

class _ConfettiOverlayState extends State<ConfettiOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_ConfettiParticle> _particles;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _particles = List.generate(widget.particleCount, (_) => _ConfettiParticle(
      color: _randomColor(),
      startX: _random.nextDouble(),
      startY: -0.1,
      velocityX: (_random.nextDouble() - 0.5) * 0.3,
      velocityY: _random.nextDouble() * 0.3 + 0.2,
      rotation: _random.nextDouble() * 2 * pi,
      rotationSpeed: (_random.nextDouble() - 0.5) * 4,
      size: _random.nextDouble() * 8 + 4,
    ));

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete?.call();
      }
    });

    _controller.forward();
  }

  Color _randomColor() {
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.purple,
      Colors.orange,
      Colors.pink,
      Colors.cyan,
    ];
    return colors[_random.nextInt(colors.length)];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return CustomPaint(
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _ConfettiParticle {
  final Color color;
  final double startX;
  final double startY;
  final double velocityX;
  final double velocityY;
  final double rotation;
  final double rotationSpeed;
  final double size;

  _ConfettiParticle({
    required this.color,
    required this.startX,
    required this.startY,
    required this.velocityX,
    required this.velocityY,
    required this.rotation,
    required this.rotationSpeed,
    required this.size,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    for (final particle in particles) {
      final x = (particle.startX + particle.velocityX * progress) * size.width;
      final y = (particle.startY + particle.velocityY * progress + 0.5 * progress * progress) * size.height;
      final opacity = (1 - progress).clamp(0.0, 1.0);

      if (y > size.height) continue;

      final paint = Paint()
        ..color = particle.color.withValues(alpha: opacity)
        ..style = PaintingStyle.fill;

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(particle.rotation + particle.rotationSpeed * progress);
      
      // Draw rectangle confetti
      canvas.drawRect(
        Rect.fromCenter(center: Offset.zero, width: particle.size, height: particle.size * 0.6),
        paint,
      );
      
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}
