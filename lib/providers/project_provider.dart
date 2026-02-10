import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/project.dart';
import '../services/database/project_database_service.dart';

final projectDatabaseServiceProvider = Provider((ref) => ProjectDatabaseService());

final projectListProvider = StateNotifierProvider<ProjectListNotifier, AsyncValue<List<Project>>>((ref) {
  return ProjectListNotifier(ref.watch(projectDatabaseServiceProvider));
});

class ProjectListNotifier extends StateNotifier<AsyncValue<List<Project>>> {
  final ProjectDatabaseService _service;

  ProjectListNotifier(this._service) : super(const AsyncValue.loading()) {
    loadProjects();
  }

  Future<void> loadProjects() async {
    try {
      final projects = await _service.getAllProjects();
      state = AsyncValue.data(projects);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addProject(Project project) async {
    try {
      await _service.saveProject(project);
      await loadProjects();
    } catch (e) {
      // Handle error
    }
  }

  Future<void> updateProject(Project project) async {
    try {
      await _service.saveProject(project);
      await loadProjects();
    } catch (e) {
      // Handle error
    }
  }

  Future<void> deleteProject(String id) async {
    try {
      await _service.deleteProject(id);
      await loadProjects();
    } catch (e) {
      // Handle error
    }
  }
}

// Selected project filter (null means "All" or "Inbox" depending on view, usually null = All)
final selectedProjectProvider = StateProvider<String?>((ref) => null);

// Projects map for easy lookup
final projectMapProvider = Provider<Map<String, Project>>((ref) {
  final projectsAsync = ref.watch(projectListProvider);
  return projectsAsync.when(
    data: (projects) => {for (var p in projects) p.id: p},
    loading: () => {},
    error: (_, __) => {},
  );
});
