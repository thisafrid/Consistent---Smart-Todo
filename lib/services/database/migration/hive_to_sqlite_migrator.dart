/// Hive to SQLite Migration Service
/// 
/// Migrates existing data from Hive to SQLite on first launch.
/// Runs once, then saves migration state to shared preferences.
library;

import 'dart:developer' as developer;
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../models/task.dart';
import '../../../models/project.dart';
import '../../../models/subtask.dart';
import '../sqlite/task_repository.dart';
import '../sqlite/project_repository.dart';
import '../sqlite/subtask_repository.dart';
import '../sqlite/sqlite_database.dart';

/// Key for storing migration status
const String _migrationCompleteKey = 'sqlite_migration_complete';

/// Migrates data from Hive to SQLite
class HiveToSqliteMigrator {
  HiveToSqliteMigrator._();
  static final HiveToSqliteMigrator instance = HiveToSqliteMigrator._();

  /// Check if migration is needed and perform it
  Future<void> migrateIfNeeded() async {
    final prefs = await SharedPreferences.getInstance();
    final migrationComplete = prefs.getBool(_migrationCompleteKey) ?? false;

    if (migrationComplete) {
      developer.log('Migration already complete, skipping', name: 'HiveToSqliteMigrator');
      return;
    }

    developer.log('Starting Hive to SQLite migration...', name: 'HiveToSqliteMigrator');

    try {
      // Initialize SQLite database first
      await SQLiteDatabase.instance.database;

      // Check if Hive has data to migrate
      final hasHiveData = await _checkHiveData();
      
      if (hasHiveData) {
        await _migrateData();
      } else {
        developer.log('No Hive data found, fresh install', name: 'HiveToSqliteMigrator');
      }

      // Mark migration complete
      await prefs.setBool(_migrationCompleteKey, true);
      developer.log('Migration completed successfully', name: 'HiveToSqliteMigrator');
    } catch (e, s) {
      developer.log(
        'Migration failed',
        name: 'HiveToSqliteMigrator',
        error: e,
        stackTrace: s,
      );
      // Don't mark as complete if failed - will retry on next launch
      rethrow;
    }
  }

  /// Check if Hive has any data
  Future<bool> _checkHiveData() async {
    try {
      // Try to open Hive boxes and check for data
      final tasksBox = await Hive.openBox<Task>('tasks');
      final projectsBox = await Hive.openBox<Project>('projects');
      final subtasksBox = await Hive.openBox<Subtask>('subtasks');

      final hasData = tasksBox.isNotEmpty || 
                      projectsBox.isNotEmpty || 
                      subtasksBox.isNotEmpty;

      developer.log(
        'Hive data check: ${tasksBox.length} tasks, '
        '${projectsBox.length} projects, ${subtasksBox.length} subtasks',
        name: 'HiveToSqliteMigrator',
      );

      return hasData;
    } catch (e) {
      developer.log('Error checking Hive data', name: 'HiveToSqliteMigrator', error: e);
      return false;
    }
  }

  /// Migrate all data from Hive to SQLite
  Future<void> _migrateData() async {
    // Migrate tasks
    await _migrateTasks();
    
    // Migrate projects
    await _migrateProjects();
    
    // Migrate subtasks
    await _migrateSubtasks();
  }

  /// Migrate tasks from Hive to SQLite
  Future<void> _migrateTasks() async {
    try {
      final tasksBox = Hive.box<Task>('tasks');
      final tasks = tasksBox.values.toList();

      developer.log('Migrating ${tasks.length} tasks...', name: 'HiveToSqliteMigrator');

      for (final task in tasks) {
        try {
          await TaskRepository.instance.addTask(task);
        } catch (e) {
          developer.log(
            'Failed to migrate task ${task.id}',
            name: 'HiveToSqliteMigrator',
            error: e,
          );
          // Continue with other tasks
        }
      }

      developer.log('Tasks migration complete', name: 'HiveToSqliteMigrator');
    } catch (e) {
      developer.log('Error migrating tasks', name: 'HiveToSqliteMigrator', error: e);
      rethrow;
    }
  }

  /// Migrate projects from Hive to SQLite
  Future<void> _migrateProjects() async {
    try {
      final projectsBox = Hive.box<Project>('projects');
      final projects = projectsBox.values.toList();

      developer.log('Migrating ${projects.length} projects...', name: 'HiveToSqliteMigrator');

      for (final project in projects) {
        try {
          await ProjectRepository.instance.addProject(project);
        } catch (e) {
          developer.log(
            'Failed to migrate project ${project.id}',
            name: 'HiveToSqliteMigrator',
            error: e,
          );
        }
      }

      developer.log('Projects migration complete', name: 'HiveToSqliteMigrator');
    } catch (e) {
      developer.log('Error migrating projects', name: 'HiveToSqliteMigrator', error: e);
      rethrow;
    }
  }

  /// Migrate subtasks from Hive to SQLite
  Future<void> _migrateSubtasks() async {
    try {
      final subtasksBox = Hive.box<Subtask>('subtasks');
      final subtasks = subtasksBox.values.toList();

      developer.log('Migrating ${subtasks.length} subtasks...', name: 'HiveToSqliteMigrator');

      for (final subtask in subtasks) {
        try {
          await SubtaskRepository.instance.addSubtask(subtask);
        } catch (e) {
          developer.log(
            'Failed to migrate subtask ${subtask.id}',
            name: 'HiveToSqliteMigrator',
            error: e,
          );
        }
      }

      developer.log('Subtasks migration complete', name: 'HiveToSqliteMigrator');
    } catch (e) {
      developer.log('Error migrating subtasks', name: 'HiveToSqliteMigrator', error: e);
      rethrow;
    }
  }

  /// Force re-migration (for testing)
  Future<void> resetMigration() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_migrationCompleteKey);
    developer.log('Migration reset', name: 'HiveToSqliteMigrator');
  }
}
