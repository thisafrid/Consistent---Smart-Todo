import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/task_filter.dart';
import '../providers/filter_provider.dart';
import 'animations/animated_filter_chip.dart';

class FilterChipBar extends ConsumerWidget {
  const FilterChipBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(taskFilterProvider);
    final notifier = ref.read(taskFilterProvider.notifier);

    if (!filter.hasFilters) {
      return const SizedBox.shrink(); // Hide if no filters active
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          // Clear All Button
          AnimatedFilterChip(
            avatar: const Icon(Icons.close, size: 16),
            label: 'Clear All',
            onPressed: () => notifier.clearAllFilters(),
            backgroundColor: Theme.of(context).colorScheme.errorContainer,
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(width: 8),

          // Status Chip
          if (filter.status != null)
            _buildChip(
              context,
              label: 'Status: ${filter.status!.name}',
              onDeleted: () => notifier.updateFilter(clearStatus: true),
            ),

          // Time Filter Chip
          if (filter.timeFilter != TimeFilter.all)
            _buildChip(
              context,
              label: filter.timeFilter.label,
              onDeleted: () => notifier.updateFilter(timeFilter: TimeFilter.all),
            ),

          // Priority Chips
          ...filter.priorities.map((priority) => _buildChip(
                context,
                label: 'Priority: ${priority.name}',
                onDeleted: () => notifier.togglePriority(priority),
              )),

          // Tag Chips
          ...filter.tags.map((tag) => _buildChip(
                context,
                label: '#$tag',
                onDeleted: () => notifier.toggleTag(tag),
              )),
        ],
      ),
    );
  }

  Widget _buildChip(
    BuildContext context, {
    required String label,
    required VoidCallback onDeleted,
  }) {
    return AnimatedFilterChip(
      label: label,
      onDeleted: onDeleted,
    );
  }
}
