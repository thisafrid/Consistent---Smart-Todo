import 'package:flutter/material.dart';
import '../models/project.dart';

/// A reusable widget for displaying project icons consistently
/// Shows emoji if available, otherwise falls back to Material icon
class ProjectIconDisplay extends StatelessWidget {
  final Project project;
  final double size;
  final Color? color;

  const ProjectIconDisplay({
    super.key,
    required this.project,
    this.size = 20,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final displayColor = color ?? project.color;

    if (project.hasEmoji) {
      // Display emoji
      return Text(
        project.emoji!,
        style: TextStyle(
          fontSize: size,
          height: 1.0,
        ),
      );
    } else {
      // Fallback to Material icon
      return Icon(
        project.icon,
        size: size,
        color: displayColor,
      );
    }
  }
}
