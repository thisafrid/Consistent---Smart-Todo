/// Empty State Widget
///
/// Shows a friendly message when there are no tasks.
/// 
/// This reusable widget provides a consistent, engaging experience
/// for users when they encounter empty screens across the app.
/// 
/// Features staggered fade-in animation for Apple-like polish.
library;

import 'package:flutter/material.dart';

import '../screens/home/home_theme.dart';

/// Empty state widget for displaying friendly messages when there's no content
/// 
/// Features:
/// - Material Design compliant
/// - Emoji support in titles
/// - Theme-aware colors (light/dark mode)
/// - Accessibility labels
/// - Optional primary and secondary action buttons
/// - Staggered fade-in animation (icon → title → subtitle → button)
class EmptyStateWidget extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onActionTap;
  final String? actionLabel;
  final VoidCallback? onSecondaryActionTap;
  final String? secondaryActionLabel;
  final String? semanticLabel;

  const EmptyStateWidget({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onActionTap,
    this.actionLabel,
    this.onSecondaryActionTap,
    this.secondaryActionLabel,
    this.semanticLabel,
  });

  /// Empty state for the main task list - no tasks at all
  const EmptyStateWidget.noTasks({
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
  const EmptyStateWidget.todayComplete({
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
  const EmptyStateWidget.noUpcoming({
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
  const EmptyStateWidget.noCompleted({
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
  const EmptyStateWidget.filteredNoResults({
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
  factory EmptyStateWidget.searchNoResults({
    Key? key,
    required String query,
    VoidCallback? onClearSearch,
  }) {
    return EmptyStateWidget(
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
  const EmptyStateWidget.emptyProject({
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
  factory EmptyStateWidget.noTaggedTasks({
    Key? key,
    required String tagName,
    VoidCallback? onAddTask,
  }) {
    return EmptyStateWidget(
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
  State<EmptyStateWidget> createState() => _EmptyStateWidgetState();
}

class _EmptyStateWidgetState extends State<EmptyStateWidget> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _iconAnimation;
  late Animation<double> _titleAnimation;
  late Animation<double> _subtitleAnimation;
  late Animation<double> _buttonAnimation;
  late Animation<Offset> _iconSlideAnimation;
  late Animation<Offset> _titleSlideAnimation;
  late Animation<Offset> _subtitleSlideAnimation;
  late Animation<Offset> _buttonSlideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Staggered fade animations
    _iconAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );
    
    _titleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.15, 0.55, curve: Curves.easeOut),
      ),
    );
    
    _subtitleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );
    
    _buttonAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.45, 0.85, curve: Curves.easeOut),
      ),
    );

    // Staggered slide animations
    _iconSlideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic),
    ));
    
    _titleSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.15, 0.55, curve: Curves.easeOutCubic),
    ));
    
    _subtitleSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.3, 0.7, curve: Curves.easeOutCubic),
    ));
    
    _buttonSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: const Interval(0.45, 0.85, curve: Curves.easeOutCubic),
    ));

    // Start the animation
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel ?? '${widget.title}. ${widget.subtitle}',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(HomeSpacing.xxxl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Animated Icon
              SlideTransition(
                position: _iconSlideAnimation,
                child: FadeTransition(
                  opacity: _iconAnimation,
                  child: Icon(
                    widget.icon,
                    size: 100,
                    color: HomeColors.textSecondary(context).withOpacity(0.3),
                  ),
                ),
              ),
              const SizedBox(height: HomeSpacing.xxl),

              // Animated Title
              SlideTransition(
                position: _titleSlideAnimation,
                child: FadeTransition(
                  opacity: _titleAnimation,
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                      letterSpacing: -0.3,
                      height: 1.4,
                      color: HomeColors.textPrimary(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: HomeSpacing.sm),

              // Animated Subtitle
              SlideTransition(
                position: _subtitleSlideAnimation,
                child: FadeTransition(
                  opacity: _subtitleAnimation,
                  child: Text(
                    widget.subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                      height: 1.5,
                      letterSpacing: 0,
                      color: HomeColors.textSecondary(context),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              // Animated Primary Action Button
              if (widget.actionLabel != null && widget.onActionTap != null) ...[
                const SizedBox(height: HomeSpacing.xxl),
                SlideTransition(
                  position: _buttonSlideAnimation,
                  child: FadeTransition(
                    opacity: _buttonAnimation,
                    child: FilledButton(
                      onPressed: widget.onActionTap,
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: HomeSpacing.xl,
                          vertical: HomeSpacing.md,
                        ),
                        minimumSize: const Size(120, 48),
                      ),
                      child: Text(widget.actionLabel!),
                    ),
                  ),
                ),
              ],

              // Secondary Action Button
              if (widget.secondaryActionLabel != null && widget.onSecondaryActionTap != null) ...[
                const SizedBox(height: HomeSpacing.md),
                SlideTransition(
                  position: _buttonSlideAnimation,
                  child: FadeTransition(
                    opacity: _buttonAnimation,
                    child: TextButton(
                      onPressed: widget.onSecondaryActionTap,
                      child: Text(widget.secondaryActionLabel!),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
