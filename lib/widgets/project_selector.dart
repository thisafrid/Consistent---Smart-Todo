import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/project.dart';
import '../providers/project_provider.dart';
import 'project_icon_display.dart';

class ProjectSelector extends ConsumerWidget {
  final String? selectedProjectId;
  final Function(String?) onProjectSelected;

  const ProjectSelector({
    super.key,
    required this.selectedProjectId,
    required this.onProjectSelected,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectListProvider);
    
    return projectsAsync.when(
      data: (projects) {
        if (projects.isEmpty) return const SizedBox.shrink();

        final selectedProject = projects.cast<Project?>().firstWhere(
          (p) => p?.id == selectedProjectId,
          orElse: () => null,
        );

        return PopupMenuButton<String?>(
          initialValue: selectedProjectId,
          tooltip: 'Select Project',
          position: PopupMenuPosition.over,
          offset: const Offset(0, -40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          onSelected: onProjectSelected,
          itemBuilder: (context) {
            return [
               const PopupMenuItem<String?>(
                value: null,
                child: Row(
                  children: [
                    Icon(Icons.inbox, color: Colors.blueGrey, size: 20),
                    SizedBox(width: 12),
                    Text('General'),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              ...projects.map((project) => PopupMenuItem<String?>(
                value: project.id,
                child: Row(
                  children: [
                    ProjectIconDisplay(project: project, size: 20),
                    const SizedBox(width: 12),
                    Text(project.name),
                  ],
                ),
              )),
            ];
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: selectedProject != null 
                  ? selectedProject.color.withOpacity(0.1) 
                  : Colors.grey.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: selectedProject != null 
                    ? selectedProject.color.withOpacity(0.3) 
                    : Colors.transparent,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                selectedProject != null
                    ? ProjectIconDisplay(
                        project: selectedProject,
                        size: 18,
                      )
                    : Icon(
                        Icons.inbox_outlined,
                        size: 18,
                        color: Colors.grey[600],
                      ),
                const SizedBox(width: 8),
                Text(
                  selectedProject?.name ?? 'General',
                  style: TextStyle(
                    color: selectedProject?.color ?? Colors.grey[700],
                    fontWeight: FontWeight.w500,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.arrow_drop_down_rounded,
                  color: selectedProject?.color ?? Colors.grey[600],
                  size: 20,
                ),
              ],
            ),
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
