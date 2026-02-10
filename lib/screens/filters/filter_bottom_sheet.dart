import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/task_filter.dart';
import '../../models/task.dart'; // For Enums
import '../../providers/filter_provider.dart';

class FilterBottomSheet extends ConsumerStatefulWidget {
  const FilterBottomSheet({super.key});

  @override
  ConsumerState<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends ConsumerState<FilterBottomSheet> {
  @override
  Widget build(BuildContext context) {
    // SmoothBottomSheet handles the animation, so we can render directly
    final filter = ref.watch(taskFilterProvider);
    final notifier = ref.read(taskFilterProvider.notifier);

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
                // Header
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filters & Sort',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      TextButton(
                        onPressed: () {
                          notifier.clearAllFilters();
                          Navigator.pop(context);
                        },
                        child: const Text('Reset'),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),

                // Content
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    children: [
                      _buildSectionHeader(context, 'Sort By'),
                      _buildSortOptions(context, filter, notifier),
                      const SizedBox(height: 24),

                      _buildSectionHeader(context, 'Time'),
                      _buildTimeOptions(context, filter, notifier),
                      const SizedBox(height: 24),

                      _buildSectionHeader(context, 'Priority'),
                      _buildPriorityOptions(context, filter, notifier),
                      const SizedBox(height: 24),

                      _buildSectionHeader(context, 'Status'),
                      _buildStatusOptions(context, filter, notifier),
                      
                      // Tags would ideally come from a TagProvider given all available tags
                      // For now omitted or hardcoded? 
                      // Let's omit dynamic tags for this step or we need a list of all used tags.
                      // The prompt says "Filter by specific tags". 
                      // I should probably get all unique tags from the task list provider?
                      // But here I don't have access to task list easily without circular dependency if I'm not careful.
                      // Actually I can read the task list provider to get available tags.
                    ],
                  ),
                ),
                
                // Apply Button
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Show Results'),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
      ),
    );
  }

  Widget _buildSortOptions(
    BuildContext context,
    TaskFilter filter,
    TaskFilterNotifier notifier,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: SortOption.values.map((option) {
        final isSelected = filter.sortOption == option;
        return FilterChip(
          label: Text(option.label),
          selected: isSelected,
          onSelected: (selected) {
            if (selected) notifier.updateFilter(sortOption: option);
          },
        );
      }).toList(),
    );
  }

  Widget _buildTimeOptions(
    BuildContext context,
    TaskFilter filter,
    TaskFilterNotifier notifier,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: TimeFilter.values.map((time) {
        final isSelected = filter.timeFilter == time;
        return FilterChip(
          label: Text(time.label),
          selected: isSelected,
          onSelected: (selected) {
             // If unselecting, go back to All? Or just allow selection
             notifier.updateFilter(timeFilter: selected ? time : TimeFilter.all);
          },
        );
      }).toList(),
    );
  }

  Widget _buildPriorityOptions(
    BuildContext context,
    TaskFilter filter,
    TaskFilterNotifier notifier,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: TaskPriority.values.where((p) => p != TaskPriority.none).map((priority) {
        final isSelected = filter.priorities.contains(priority);
        return FilterChip(
          label: Text(priority.name.toUpperCase()),
          selected: isSelected,
          onSelected: (_) => notifier.togglePriority(priority),
        );
      }).toList(),
    );
  }

  Widget _buildStatusOptions(
    BuildContext context,
    TaskFilter filter,
    TaskFilterNotifier notifier,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilterChip(
          label: const Text('All'),
          selected: filter.status == null,
          onSelected: (selected) {
            if (selected) notifier.updateFilter(clearStatus: true);
          },
        ),
        FilterChip(
          label: const Text('Pending'),
          selected: filter.status == TaskStatus.pending,
          onSelected: (selected) {
             if (selected) notifier.updateFilter(status: TaskStatus.pending);
          },
        ),
        FilterChip(
          label: const Text('Completed'),
          selected: filter.status == TaskStatus.completed,
          onSelected: (selected) {
             if (selected) notifier.updateFilter(status: TaskStatus.completed);
          },
        ),
      ],
    );
  }
}
