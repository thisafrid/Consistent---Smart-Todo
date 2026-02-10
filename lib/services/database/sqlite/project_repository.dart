/// Project Repository
/// 
/// SQLite-based project persistence layer.
library;

import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';
import '../../../models/project.dart';
import 'sqlite_database.dart';

/// Repository for project CRUD operations using SQLite
class ProjectRepository {
  ProjectRepository._();
  static final ProjectRepository instance = ProjectRepository._();

  /// Get database instance
  Future<Database> get _db async => SQLiteDatabase.instance.database;

  /// Add a new project
  Future<String> addProject(Project project) async {
    try {
      final db = await _db;
      await db.insert('projects', _projectToMap(project));
      developer.log('Project added: ${project.id}', name: 'ProjectRepository');
      return project.id;
    } catch (e, s) {
      developer.log('Failed to add project', name: 'ProjectRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Update an existing project
  Future<void> updateProject(Project project) async {
    try {
      final db = await _db;
      await db.update(
        'projects',
        _projectToMap(project),
        where: 'id = ?',
        whereArgs: [project.id],
      );
      developer.log('Project updated: ${project.id}', name: 'ProjectRepository');
    } catch (e, s) {
      developer.log('Failed to update project', name: 'ProjectRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Delete a project by ID
  Future<void> deleteProject(String id) async {
    try {
      final db = await _db;
      await db.delete('projects', where: 'id = ?', whereArgs: [id]);
      developer.log('Project deleted: $id', name: 'ProjectRepository');
    } catch (e, s) {
      developer.log('Failed to delete project', name: 'ProjectRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get all projects
  Future<List<Project>> getAllProjects() async {
    try {
      final db = await _db;
      final maps = await db.query('projects', orderBy: 'sort_order ASC, created_at ASC');
      developer.log('Retrieved ${maps.length} projects', name: 'ProjectRepository');
      return maps.map(_mapToProject).toList();
    } catch (e, s) {
      developer.log('Failed to get all projects', name: 'ProjectRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get active (non-archived) projects
  Future<List<Project>> getActiveProjects() async {
    try {
      final db = await _db;
      final maps = await db.query(
        'projects',
        where: 'is_archived = ?',
        whereArgs: [0],
        orderBy: 'sort_order ASC, created_at ASC',
      );
      return maps.map(_mapToProject).toList();
    } catch (e, s) {
      developer.log('Failed to get active projects', name: 'ProjectRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  /// Get a project by ID
  Future<Project?> getProject(String id) async {
    try {
      final db = await _db;
      final maps = await db.query('projects', where: 'id = ?', whereArgs: [id]);
      if (maps.isEmpty) return null;
      return _mapToProject(maps.first);
    } catch (e, s) {
      developer.log('Failed to get project', name: 'ProjectRepository', error: e, stackTrace: s);
      rethrow;
    }
  }

  // ========== Conversion Methods ==========

  /// Convert Project to SQLite map
  Map<String, dynamic> _projectToMap(Project project) {
    return {
      'id': project.id,
      'name': project.name,
      'color_value': project.colorValue,
      'icon_code_point': project.iconCodePoint,
      'created_at': project.createdAt.millisecondsSinceEpoch,
      'is_archived': project.isArchived ? 1 : 0,
      'sort_order': project.sortOrder,
      'emoji': project.emoji,
    };
  }

  /// Convert SQLite map to Project
  Project _mapToProject(Map<String, dynamic> map) {
    return Project(
      id: map['id'] as String,
      name: map['name'] as String,
      colorValue: map['color_value'] as int,
      iconCodePoint: map['icon_code_point'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      isArchived: (map['is_archived'] as int?) == 1,
      sortOrder: map['sort_order'] as int? ?? 0,
      emoji: map['emoji'] as String?,
    );
  }
}
