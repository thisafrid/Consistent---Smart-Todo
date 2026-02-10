import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/project.dart';

class ProjectDatabaseService {
  static const String boxName = 'projects';

  Future<Box<Project>> _getBox() async {
    if (Hive.isBoxOpen(boxName)) {
      return Hive.box<Project>(boxName);
    }
    return await Hive.openBox<Project>(boxName);
  }

  Future<void> initDefaultProjects() async {
    final box = await _getBox();
    
    // Migration: Rename existing "Inbox" to "General"
    if (box.isNotEmpty) {
      try {
        final existingInbox = box.values.cast<Project?>().firstWhere(
          (p) => p?.name == 'Inbox',
          orElse: () => null,
        );
        
        if (existingInbox != null) {
          final updatedGeneral = existingInbox.copyWith(
            name: 'General',
            icon: Icons.list_alt, // Changed to a more "General" icon
          );
          await box.put(existingInbox.id, updatedGeneral);
        }
      } catch (e) {
        // Ignore errors during migration check
      }
    }

    if (box.isEmpty) {
      final defaultProjects = [
        Project.create(
          name: 'General',
          color: Colors.blue,
          icon: Icons.list_alt,
          sortOrder: 0,
        ),
        Project.create(
          name: 'Personal',
          color: Colors.purple,
          icon: Icons.person,
          sortOrder: 1,
        ),
        Project.create(
          name: 'Work',
          color: Colors.orange,
          icon: Icons.work,
          sortOrder: 2,
        ),
        Project.create(
          name: 'Shopping',
          color: Colors.green,
          icon: Icons.shopping_cart,
          sortOrder: 3,
        ),
        Project.create(
          name: 'Health',
          color: Colors.red,
          icon: Icons.favorite,
          sortOrder: 4,
        ),
      ];

      for (var project in defaultProjects) {
        await box.put(project.id, project);
      }
    }
  }

  Future<List<Project>> getAllProjects() async {
    final box = await _getBox();
    final projects = box.values.toList();
    projects.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return projects;
  }

  Future<void> saveProject(Project project) async {
    final box = await _getBox();
    await box.put(project.id, project);
  }

  Future<void> deleteProject(String id) async {
    final box = await _getBox();
    await box.delete(id);
  }
}
