import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'project.g.dart';

@HiveType(typeId: 9) // Changed unique ID to avoid conflict with TaskFilter
class Project {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String name;

  @HiveField(2)
  final int colorValue; // Storing Color as int (0xFFAARRGGBB)

  @HiveField(3)
  final int iconCodePoint; // Storing IconData codePoint

  @HiveField(4)
  final DateTime createdAt;

  @HiveField(5)
  final bool isArchived;

  @HiveField(6)
  final int sortOrder;

  @HiveField(7)
  final String? emoji; // Optional emoji (takes priority over iconCodePoint)

  const Project({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.iconCodePoint,
    required this.createdAt,
    this.isArchived = false,
    this.sortOrder = 0,
    this.emoji,
  });

  // Helper getters
  Color get color => Color(colorValue);
  IconData get icon => IconData(iconCodePoint, fontFamily: 'MaterialIcons');
  bool get hasEmoji => emoji != null && emoji!.isNotEmpty;
  
  // Default emoji for new projects
  static const String defaultEmoji = '📁';

  // Factory for default/new projects
  factory Project.create({
    required String name,
    required Color color,
    IconData? icon,
    String? emoji,
    int sortOrder = 0,
  }) {
    return Project(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      colorValue: color.value,
      iconCodePoint: icon?.codePoint ?? Icons.folder.codePoint,
      createdAt: DateTime.now(),
      sortOrder: sortOrder,
      emoji: emoji ?? defaultEmoji, // Default to folder emoji
    );
  }

  Project copyWith({
    String? name,
    Color? color,
    IconData? icon,
    bool? isArchived,
    int? sortOrder,
    String? emoji,
  }) {
    return Project(
      id: id,
      name: name ?? this.name,
      colorValue: color?.value ?? this.colorValue,
      iconCodePoint: icon?.codePoint ?? this.iconCodePoint,
      createdAt: createdAt,
      isArchived: isArchived ?? this.isArchived,
      sortOrder: sortOrder ?? this.sortOrder,
      emoji: emoji ?? this.emoji,
    );
  }
}
