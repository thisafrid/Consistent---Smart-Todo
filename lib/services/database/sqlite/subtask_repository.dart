/// Subtask Repository
/// 
/// SQLite-based subtask persistence layer.
library;

import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';
import '../../../models/subtask.dart';
import 'sqlite_database.dart';

/// Repository for subtask CRUD operations using SQLite
class SubtaskRepository {
  SubtaskRepository._();
  static final SubtaskRepository instance = SubtaskRepository._();

  /// Get database instance
  Future<Database> get _db async => SQLiteDatabase.instance.database;

  /// Add a new subtask
  Future<String> addSubtask(Subtask subtask) async {
    try {
      final db = await _db;
      await db.insert('subtasks', _subtaskToMap(subtask));
      developer.log('Subtask added: ${subtask.id}', name: 'SubtaskRepository');
      return subtask.id;
    } catch (e, s) {
      developer.log('Failed to add subtask', name: 'SubtaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Update an existing subtask
  Future<void> updateSubtask(Subtask subtask) async {
    try {
      final db = await _db;
      await db.update(
        'subtasks',
        _subtaskToMap(subtask),
        where: 'id = ?',
        whereArgs: [subtask.id],
      );
      developer.log('Subtask updated: ${subtask.id}', name: 'SubtaskRepository');
    } catch (e, s) {
      developer.log('Failed to update subtask', name: 'SubtaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Delete a subtask by ID
  Future<void> deleteSubtask(String id) async {
    try {
      final db = await _db;
      await db.delete('subtasks', where: 'id = ?', whereArgs: [id]);
      developer.log('Subtask deleted: $id', name: 'SubtaskRepository');
    } catch (e, s) {
      developer.log('Failed to delete subtask', name: 'SubtaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get subtasks for a parent task
  Future<List<Subtask>> getSubtasksForTask(String parentTaskId) async {
    try {
      final db = await _db;
      final maps = await db.query(
        'subtasks',
        where: 'parent_task_id = ?',
        whereArgs: [parentTaskId],
        orderBy: 'sort_order ASC, created_at ASC',
      );
      developer.log('Retrieved ${maps.length} subtasks for task $parentTaskId', name: 'SubtaskRepository');
      return maps.map(_mapToSubtask).toList();
    } catch (e, s) {
      developer.log('Failed to get subtasks', name: 'SubtaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Delete all subtasks for a parent task
  Future<int> deleteSubtasksForTask(String parentTaskId) async {
    try {
      final db = await _db;
      final count = await db.delete(
        'subtasks',
        where: 'parent_task_id = ?',
        whereArgs: [parentTaskId],
      );
      developer.log('Deleted $count subtasks for task $parentTaskId', name: 'SubtaskRepository');
      return count;
    } catch (e, s) {
      developer.log('Failed to delete subtasks', name: 'SubtaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get all subtasks
  Future<List<Subtask>> getAllSubtasks() async {
    try {
      final db = await _db;
      final maps = await db.query('subtasks', orderBy: 'created_at DESC');
      return maps.map(_mapToSubtask).toList();
    } catch (e, s) {
      developer.log('Failed to get all subtasks', name: 'SubtaskRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  // ========== Conversion Methods ==========

  /// Convert Subtask to SQLite map
  Map<String, dynamic> _subtaskToMap(Subtask subtask) {
    return {
      'id': subtask.id,
      'title': subtask.title,
      'is_completed': subtask.isCompleted ? 1 : 0,
      'parent_task_id': subtask.parentTaskId,
      'created_at': subtask.createdAt.millisecondsSinceEpoch,
      'sort_order': subtask.sortOrder,
      'completed_at': subtask.completedAt?.millisecondsSinceEpoch,
    };
  }

  /// Convert SQLite map to Subtask
  Subtask _mapToSubtask(Map<String, dynamic> map) {
    return Subtask(
      id: map['id'] as String,
      title: map['title'] as String,
      isCompleted: (map['is_completed'] as int?) == 1,
      parentTaskId: map['parent_task_id'] as String,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      sortOrder: map['sort_order'] as int? ?? 0,
      completedAt: map['completed_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['completed_at'] as int)
          : null,
    );
  }
}
