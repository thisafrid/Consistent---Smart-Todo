/// Empty State Widget
///
/// Shows a friendly message when there are no tasks.
library;

import 'package:flutter/material.dart';

import 'home_theme.dart';

/// Empty state for when there are no tasks
class EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onActionTap;
  final String? actionLabel;
  final VoidCallback? onSecondaryActionTap;
  final String? secondaryActionLabel;
  final String? semanticLabel;

  const EmptyState({
    super.key,
    this.title = 'All caught up!',
    this.subtitle = 'Tap + to add your first task',
    this.icon = Icons.check_circle_outline,
    this.onActionTap,
    this.actionLabel,
    this.onSecondaryActionTap,
    this.secondaryActionLabel,
    this.semanticLabel,
  });

  /// Empty state for the main task list - no tasks at all
  const EmptyState.noTasks({
    super.key,
    this.onActionTap,
  })  : title = 'Your mind is clear! 🧘',
        subtitle = 'Tap the + button to add your first task',
        icon = Icons.spa,
        actionLabel = null,
        onSecondaryActionTap = null,
        secondaryActionLabel = null,
        semanticLabel = 'No tasks. Your mind is clear. Tap the plus button to add your first task.';

  /// Empty state for today's tasks - all clear for today
  const EmptyState.todayComplete({
    super.key,
    this.onActionTap,
  })  : title = 'All clear for today! 🎉',
        subtitle = 'Enjoy your free time or plan ahead',
        icon = Icons.celebration,
        actionLabel = 'View Upcoming',
        onSecondaryActionTap = null,
        secondaryActionLabel = null,
        semanticLabel = 'All clear for today! Enjoy your free time or plan ahead.';

  /// Empty state for upcoming tasks
  const EmptyState.noUpcoming({
    super.key,
    this.onActionTap,
  })  : title = 'No upcoming tasks',
        subtitle = "You're all clear!",
        icon = Icons.calendar_today_outlined,
        actionLabel = null,
        onSecondaryActionTap = null,
        secondaryActionLabel = null,
        semanticLabel = 'No upcoming tasks. You are all clear.';

  /// Empty state for completed tasks (logbook)
  const EmptyState.noCompleted({
    super.key,
    this.onActionTap,
  })  : title = 'No completed tasks yet',
        subtitle = 'Completed tasks will appear here',
        icon = Icons.emoji_events_outlined,
        actionLabel = null,
        onSecondaryActionTap = null,
        secondaryActionLabel = null,
        semanticLabel = 'No completed tasks yet. Completed tasks will appear here.';

  /// Empty state for filtered view with no results
  const EmptyState.filteredNoResults({
    super.key,
    this.onActionTap,
  })  : title = 'No tasks match your filters',
        subtitle = 'Try adjusting your filter criteria',
        icon = Icons.filter_list_off,
        actionLabel = 'Clear Filters',
        onSecondaryActionTap = null,
        secondaryActionLabel = null,
        semanticLabel = 'No tasks match your filters. Try adjusting your filter criteria.';

  /// Empty state for search with no results
  factory EmptyState.searchNoResults({
    Key? key,
    required String query,
    VoidCallback? onClearSearch,
  }) {
    return EmptyState(
      key: key,
      title: 'No tasks found',
      subtitle: query.isEmpty 
          ? 'Try different keywords or check spelling'
          : 'No results for "$query"',
      icon: Icons.search_off,
      actionLabel: 'Clear Search',
      onActionTap: onClearSearch,
      semanticLabel: 'No tasks found for $query. Try different keywords or check spelling.',
    );
  }

  /// Empty state for empty project
  const EmptyState.emptyProject({
    super.key,
    this.onActionTap,
  })  : title = 'This project is empty',
        subtitle = 'Add tasks to start organizing',
        icon = Icons.folder_outlined,
        actionLabel = 'Add Task',
        onSecondaryActionTap = null,
        secondaryActionLabel = null,
        semanticLabel = 'This project is empty. Add tasks to start organizing.';

  /// Empty state for tag view with no tagged tasks
  factory EmptyState.noTaggedTasks({
    Key? key,
    required String tagName,
    VoidCallback? onAddTask,
  }) {
    return EmptyState(
      key: key,
      title: 'No tasks with this tag',
      subtitle: 'Create tasks and add #$tagName',
      icon: Icons.local_offer_outlined,
      actionLabel: 'Add Task',
      onActionTap: onAddTask,
      semanticLabel: 'No tasks with tag $tagName. Create tasks and add the tag.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? '$title. $subtitle',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(HomeSpacing.xxxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon
              Semantics(
                label: 'Empty state icon',
                child: Icon(
                  icon,
                  size: 100,
                  color: HomeColors.textSecondary(context).withValues(alpha: 0.3),
                ),
              ),
              const SizedBox(height: HomeSpacing.xxl),

              // Title
              Text(
                title,
                style: HomeTypography.emptyTitle.copyWith(
                  color: HomeColors.textPrimary(context),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: HomeSpacing.sm),

              // Subtitle
              Text(
                subtitle,
                style: HomeTypography.emptySubtitle.copyWith(
                  color: HomeColors.textSecondary(context),
                ),
                textAlign: TextAlign.center,
              ),

              // Action buttons
              if (actionLabel != null && onActionTap != null) ...{
                const SizedBox(height: HomeSpacing.xl),
                FilledButton(
                  onPressed: onActionTap,
                  style: FilledButton.styleFrom(
                    backgroundColor: HomeColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: HomeSpacing.xl,
                      vertical: HomeSpacing.md,
                    ),
                    minimumSize: const Size(120, 48),
                  ),
                  child: Text(actionLabel!),
                ),
              },

              // Secondary action button
              if (secondaryActionLabel != null && onSecondaryActionTap != null) ...{
                const SizedBox(height: HomeSpacing.md),
                TextButton(
                  onPressed: onSecondaryActionTap,
                  child: Text(secondaryActionLabel!),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}
