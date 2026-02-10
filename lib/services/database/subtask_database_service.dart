/// Subtask Database Service
///
/// Provides persistent storage for subtasks using Hive NoSQL database.
library;

import 'dart:developer' as developer;
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/subtask.dart';
import 'database_error.dart';

/// Service for managing subtask persistence with Hive database
class SubtaskDatabaseService {
  static const String _boxName = 'subtasks';
  static SubtaskDatabaseService? _instance;
  Box<Subtask>? _subtaskBox;
  bool _isInitialized = false;

  // Private constructor for singleton
  SubtaskDatabaseService._();

  /// Get singleton instance
  static SubtaskDatabaseService get instance {
    _instance ??= SubtaskDatabaseService._();
    return _instance!;
  }

  /// Initialize the database
  Future<void> initialize() async {
    if (_isInitialized) {
      developer.log('Subtask database already initialized', name: 'SubtaskDatabaseService');
      return;
    }

    try {
      developer.log('Initializing subtask database...', name: 'SubtaskDatabaseService');
      
      _subtaskBox = await Hive.openBox<Subtask>(_boxName);
      _isInitialized = true;
      
      developer.log(
        'Subtask database initialized with ${_subtaskBox!.length} subtasks',
        name: 'SubtaskDatabaseService',
      );
    } catch (e, stackTrace) {
      developer.log(
        'Subtask database initialization failed',
        name: 'SubtaskDatabaseService',
        error: e,
        stackTrace: stackTrace,
      );

      // Attempt to recover from corruption
      if (e.toString().contains('corrupt') || 
          e.toString().contains('invalid') ||
          e.toString().contains('HiveError')) {
        try {
          await Hive.deleteBoxFromDisk(_boxName);
          _subtaskBox = await Hive.openBox<Subtask>(_boxName);
          _isInitialized = true;
        } catch (recoveryError, recoveryStackTrace) {
          throw DatabaseCorruptionException(
            'Failed to recover subtask database',
            originalError: recoveryError,
            stackTrace: recoveryStackTrace,
          );
        }
      } else {
        throw DatabaseInitException(
          'Failed to initialize subtask database',
          originalError: e,
          stackTrace: stackTrace,
        );
      }
    }
  }

  void _ensureInitialized() {
    if (!_isInitialized || _subtaskBox == null) {
      throw DatabaseException(
        'Subtask database not initialized. Call initialize() first.',
      );
    }
  }

  /// Add a new subtask
  Future<String> addSubtask(Subtask subtask) async {
    _ensureInitialized();
    
    try {
      await _subtaskBox!.put(subtask.id, subtask);
      developer.log('Added subtask: ${subtask.id}', name: 'SubtaskDatabaseService');
      return subtask.id;
    } catch (e, stackTrace) {
      throw DatabaseWriteException(
        'Failed to add subtask: ${subtask.id}',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Update a subtask
  Future<void> updateSubtask(Subtask subtask) async {
    _ensureInitialized();
    
    try {
      await _subtaskBox!.put(subtask.id, subtask);
      developer.log('Updated subtask: ${subtask.id}', name: 'SubtaskDatabaseService');
    } catch (e, stackTrace) {
      throw DatabaseWriteException(
        'Failed to update subtask: ${subtask.id}',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Delete a subtask
  Future<void> deleteSubtask(String id) async {
    _ensureInitialized();
    
    try {
      await _subtaskBox!.delete(id);
      developer.log('Deleted subtask: $id', name: 'SubtaskDatabaseService');
    } catch (e, stackTrace) {
      throw DatabaseWriteException(
        'Failed to delete subtask: $id',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get a subtask by ID
  Subtask? getSubtask(String id) {
    _ensureInitialized();
    return _subtaskBox!.get(id);
  }

  /// Get all subtasks for a parent task
  List<Subtask> getSubtasksByParentId(String parentTaskId) {
    _ensureInitialized();
    
    try {
      final subtasks = _subtaskBox!.values
          .where((subtask) => subtask.parentTaskId == parentTaskId)
          .toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
      
      developer.log(
        'Retrieved ${subtasks.length} subtasks for task: $parentTaskId',
        name: 'SubtaskDatabaseService',
      );
      return subtasks;
    } catch (e, stackTrace) {
      throw DatabaseReadException(
        'Failed to get subtasks for task: $parentTaskId',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Delete all subtasks for a parent task
  Future<void> deleteSubtasksByParentId(String parentTaskId) async {
    _ensureInitialized();
    
    try {
      final subtaskIds = _subtaskBox!.values
          .where((subtask) => subtask.parentTaskId == parentTaskId)
          .map((subtask) => subtask.id)
          .toList();
      
      for (final id in subtaskIds) {
        await _subtaskBox!.delete(id);
      }
      
      developer.log(
        'Deleted ${subtaskIds.length} subtasks for task: $parentTaskId',
        name: 'SubtaskDatabaseService',
      );
    } catch (e, stackTrace) {
      throw DatabaseWriteException(
        'Failed to delete subtasks for task: $parentTaskId',
        originalError: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Get count of completed subtasks for a parent task
  int getCompletedCount(String parentTaskId) {
    _ensureInitialized();
    return _subtaskBox!.values
        .where((s) => s.parentTaskId == parentTaskId && s.isCompleted)
        .length;
  }

  /// Get total count of subtasks for a parent task
  int getTotalCount(String parentTaskId) {
    _ensureInitialized();
    return _subtaskBox!.values
        .where((s) => s.parentTaskId == parentTaskId)
        .length;
  }

  /// Close the database
  Future<void> close() async {
    if (_subtaskBox?.isOpen ?? false) {
      await _subtaskBox!.close();
      _isInitialized = false;
      developer.log('Subtask database closed', name: 'SubtaskDatabaseService');
    }
  }

  bool get isInitialized => _isInitialized;
}
