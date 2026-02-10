import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/project.dart';
import 'project_icon_display.dart';

/// Animated Project Chip with smooth transitions
/// 
/// Features:
/// - Animated color transitions
/// - Scale bounce on selection
/// - Border width animation
/// - Icon color morphing
class ProjectChip extends StatefulWidget {
  final Project project;
  final bool isSelected;
  final VoidCallback? onTap;

  const ProjectChip({
    super.key,
    required this.project,
    this.isSelected = false,
    this.onTap,
  });

  @override
  State<ProjectChip> createState() => _ProjectChipState();
}

class _ProjectChipState extends State<ProjectChip> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.08).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.08, end: 1.0).chain(CurveTween(curve: Curves.easeIn)),
        weight: 50,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(ProjectChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Trigger bounce animation when selection changes
    if (oldWidget.isSelected != widget.isSelected && widget.isSelected) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.selectionClick();
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.project.color;
    final isSelected = widget.isSelected;

    return GestureDetector(
      onTap: _handleTap,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? color : Colors.grey.withOpacity(0.3),
              width: isSelected ? 1.5 : 1.0,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: color.withOpacity(0.2),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated icon/emoji
              TweenAnimationBuilder<double>(
                tween: Tween(
                  begin: 0.0,
                  end: isSelected ? 1.0 : 0.0,
                ),
                duration: const Duration(milliseconds: 200),
                builder: (context, value, child) {
                  final iconSize = 16 + (value * 2);
                  return ProjectIconDisplay(
                    project: widget.project,
                    size: iconSize,
                    color: Color.lerp(Colors.grey, color, value),
                  );
                },
              ),
              const SizedBox(width: 6),
              // Animated text
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  color: isSelected ? color : Colors.grey[700],
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                ),
                child: Text(widget.project.name),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
