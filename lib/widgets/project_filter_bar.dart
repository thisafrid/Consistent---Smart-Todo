import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/project_provider.dart';
import '../widgets/project_chip.dart';
import '../screens/projects/projects_screen.dart';
import '../utils/smooth_page_route.dart';

class ProjectFilterBar extends ConsumerWidget {
  const ProjectFilterBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projectsAsync = ref.watch(projectListProvider);
    final selectedProjectId = ref.watch(selectedProjectProvider);

    return projectsAsync.when(
      data: (projects) {
        if (projects.isEmpty) return const SizedBox.shrink();

        return SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              // "All" / "Overview" Chip (optional, maybe clear selection?)
              GestureDetector(
                onTap: () => ref.read(selectedProjectProvider.notifier).state = null,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: selectedProjectId == null
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selectedProjectId == null
                          ? Theme.of(context).colorScheme.primary
                          : Colors.grey.withOpacity(0.3),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'All Tasks',
                      style: TextStyle(
                        color: selectedProjectId == null ? Colors.white : Colors.grey[700],
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),

              // Project Chips
              ...projects.map((project) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ProjectChip(
                    project: project,
                    isSelected: project.id == selectedProjectId,
                    onTap: () {
                      ref.read(selectedProjectProvider.notifier).state = project.id;
                    },
                  ),
                );
              }),
              
              // Manage Projects Button
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: IconButton(
                  icon: const Icon(Icons.add, size: 24),
                  onPressed: () {
                    Navigator.push(
                      context,
                      SmoothPageRoute(page: const ProjectsScreen()),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }
}
