/// Project Selector Tile Widget
///
/// A tile that displays the current project and opens a bottom sheet for selection.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/project.dart';
import '../providers/project_provider.dart';
import 'project_icon_display.dart';
import '../utils/smooth_bottom_sheet.dart';

/// A tile widget for selecting a project
class ProjectSelectorTile extends ConsumerWidget {
  final String? selectedProjectId;
  final ValueChanged<String?> onProjectChanged;

  const ProjectSelectorTile({
    super.key,
    required this.selectedProjectId,
    required this.onProjectChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectListProvider);
    final projectMap = ref.watch(projectMapProvider);
    final selectedProject = selectedProjectId != null 
        ? projectMap[selectedProjectId] 
        : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Extract projects list from AsyncValue
    final projects = projectsAsync.valueOrNull ?? [];

    return InkWell(
      onTap: () => _showProjectPicker(context, projects),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isDark
                ? Colors.white.withValues(alpha: 0.1)
                : Colors.grey.shade300,
          ),
        ),
        child: Row(
          children: [
            // Project color dot
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: selectedProject?.color ?? Colors.grey,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 12),
            
            // Project icon/emoji
            selectedProject != null
                ? ProjectIconDisplay(
                    project: selectedProject,
                    size: 20,
                  )
                : Icon(
                    Icons.inbox_rounded,
                    color: Colors.grey,
                    size: 20,
                  ),
            const SizedBox(width: 10),
            
            // Project name
            Expanded(
              child: Text(
                selectedProject?.name ?? 'No Project',
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            
            // Chevron
            Icon(
              Icons.chevron_right_rounded,
              color: isDark ? Colors.white54 : Colors.grey.shade600,
            ),
          ],
        ),
      ),
    );
  }

  void _showProjectPicker(BuildContext context, List<Project> projects) {
    HapticFeedback.selectionClick();
    
    SmoothBottomSheet.show(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _ProjectPickerSheet(
        projects: projects,
        selectedProjectId: selectedProjectId,
        onProjectSelected: (projectId) {
          onProjectChanged(projectId);
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _ProjectPickerSheet extends StatelessWidget {
  final List<Project> projects;
  final String? selectedProjectId;
  final ValueChanged<String?> onProjectSelected;

  const _ProjectPickerSheet({
    required this.projects,
    required this.selectedProjectId,
    required this.onProjectSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: isDark ? Colors.white24 : Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Text(
                  'Select Project',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => onProjectSelected(null),
                  child: const Text('Clear'),
                ),
              ],
            ),
          ),
          
          const Divider(height: 1),
          
          // Project list
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: projects.length,
              itemBuilder: (context, index) {
                final project = projects[index];
                final isSelected = project.id == selectedProjectId;
                
                return _ProjectListItem(
                  project: project,
                  isSelected: isSelected,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onProjectSelected(project.id);
                  },
                );
              },
            ),
          ),
          
          SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
        ],
      ),
    );
  }
}

class _ProjectListItem extends StatelessWidget {
  final Project project;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProjectListItem({
    required this.project,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        color: isSelected
            ? project.color.withValues(alpha: isDark ? 0.15 : 0.1)
            : Colors.transparent,
        child: Row(
          children: [
            // Color dot
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: project.color,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 14),
            
            // Icon/Emoji
            ProjectIconDisplay(
              project: project,
              size: 22,
            ),
            const SizedBox(width: 12),
            
            // Name
            Expanded(
              child: Text(
                project.name,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ),
            
            // Checkmark if selected
            if (isSelected)
              Icon(
                Icons.check_circle,
                color: project.color,
                size: 22,
              ),
          ],
        ),
      ),
    );
  }
}

/// Compact project chip for display
class ProjectChipDisplay extends StatelessWidget {
  final Project project;

  const ProjectChipDisplay({
    super.key,
    required this.project,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: project.color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: project.color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            project.name,
            style: TextStyle(
              color: project.color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
