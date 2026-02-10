import 'package:hive/hive.dart';

part 'subtask.g.dart';

/// Represents a subtask/checklist item belonging to a parent task
@HiveType(typeId: 12)
class Subtask {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String title;

  @HiveField(2)
  final bool isCompleted;

  @HiveField(3)
  final String parentTaskId;

  @HiveField(4)
  final DateTime createdAt;

  @HiveField(5)
  final int sortOrder;

  @HiveField(6)
  final DateTime? completedAt;

  const Subtask({
    required this.id,
    required this.title,
    required this.parentTaskId,
    required this.createdAt,
    this.isCompleted = false,
    this.sortOrder = 0,
    this.completedAt,
  });

  /// Create a new subtask with generated ID
  factory Subtask.create({
    required String title,
    required String parentTaskId,
    int sortOrder = 0,
  }) {
    return Subtask(
      id: '${DateTime.now().millisecondsSinceEpoch}_sub',
      title: title,
      parentTaskId: parentTaskId,
      createdAt: DateTime.now(),
      sortOrder: sortOrder,
    );
  }

  /// Mark subtask as completed
  Subtask complete() {
    return copyWith(
      isCompleted: true,
      completedAt: DateTime.now(),
    );
  }

  /// Mark subtask as incomplete
  Subtask uncomplete() {
    return Subtask(
      id: id,
      title: title,
      parentTaskId: parentTaskId,
      createdAt: createdAt,
      isCompleted: false,
      sortOrder: sortOrder,
      completedAt: null,
    );
  }

  Subtask copyWith({
    String? id,
    String? title,
    bool? isCompleted,
    String? parentTaskId,
    DateTime? createdAt,
    int? sortOrder,
    DateTime? completedAt,
  }) {
    return Subtask(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      parentTaskId: parentTaskId ?? this.parentTaskId,
      createdAt: createdAt ?? this.createdAt,
      sortOrder: sortOrder ?? this.sortOrder,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'isCompleted': isCompleted,
    'parentTaskId': parentTaskId,
    'createdAt': createdAt.toIso8601String(),
    'sortOrder': sortOrder,
    'completedAt': completedAt?.toIso8601String(),
  };

  factory Subtask.fromJson(Map<String, dynamic> json) {
    return Subtask(
      id: json['id'] as String,
      title: json['title'] as String,
      isCompleted: json['isCompleted'] as bool? ?? false,
      parentTaskId: json['parentTaskId'] as String,
      createdAt: DateTime.parse(json['createdAt'] as String),
      sortOrder: json['sortOrder'] as int? ?? 0,
      completedAt: json['completedAt'] != null
          ? DateTime.parse(json['completedAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Subtask && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Subtask(id: $id, title: $title, isCompleted: $isCompleted)';
}
