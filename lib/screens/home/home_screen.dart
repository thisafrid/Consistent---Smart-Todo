import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:developer' as developer;
import 'package:hive_flutter/hive_flutter.dart';

import '../../models/models.dart';
import '../../models/task_filter.dart';
import '../../models/search_query.dart'; // Add search query import
import '../../providers/task_list_provider.dart';
import '../../providers/filter_provider.dart';
import '../../providers/project_provider.dart'; // Add project provider import
import '../../providers/search_provider.dart'; // Add search provider
import '../../widgets/search/search_bar_widget.dart'; // Add search bar
import '../../widgets/search/search_results_list.dart'; // Add search results
import '../quick_add/quick_add_sheet.dart';
import '../filters/filter_screen.dart';
import '../task_details/task_details_screen.dart';
import '../calendar/calendar_screen.dart'; // Calendar view import
import '../../widgets/filter_chip_bar.dart';
import '../../widgets/empty_state_widget.dart';
import 'home_theme.dart';
import 'section_header.dart';
import 'task_item.dart';
import '../../widgets/project_filter_bar.dart'; // Add project filter bar import
import '../settings/settings_screen.dart'; // Add settings screen import
import 'completed_tasks_screen.dart'; // Add completed tasks screen import
import 'recurring_tasks_screen.dart';
import '../../widgets/animations/appearing_task_widget.dart';
import '../../widgets/animations/animated_floating_action_button.dart';
import '../../utils/smooth_page_route.dart';
import '../../utils/smooth_bottom_sheet.dart';
import '../add_task/add_task_screen.dart';
import '../../services/notifications/notification_navigation_service.dart';
import '../../widgets/reschedule/reschedule_bottom_sheet.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();
  bool _isScrolled = false;
  bool _isSearchActive = false; // Track search state
  bool _wasPaused = false; // Track if app was actually paused (not just inactive)
  DateTime? _lastPausedTime;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addObserver(this);
    
    // Check for pending reschedule action on initial load
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkPendingRescheduleAction();
    });
  }

  /// Check and handle pending reschedule action from notification
  Future<void> _checkPendingRescheduleAction() async {
    try {
      final taskId = await NotificationNavigationService.instance
          .checkAndConsumePendingRescheduleAction();
      
      if (taskId != null && mounted) {
        developer.log('Found pending reschedule for task: $taskId', name: 'HomeScreen');
        
        final task = await NotificationNavigationService.instance.getTaskById(taskId);
        if (task != null && mounted) {
          // Navigate to task details and open reschedule sheet
          await _openTaskDetailsWithReschedule(task);
        }
      }
    } catch (e) {
      developer.log('Error checking pending reschedule: $e', name: 'HomeScreen');
    }
  }

  /// Open task details and show reschedule bottom sheet
  Future<void> _openTaskDetailsWithReschedule(Task task) async {
    // First navigate to task details
    await openTaskDetails(context, task);
    
    // Then open reschedule bottom sheet after a small delay
    await Future.delayed(const Duration(milliseconds: 300));
    if (mounted) {
      showRescheduleBottomSheet(context, task);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    super.didChangeAppLifecycleState(state);
    
    // Track when app is actually paused (background), not just inactive (notification shade)
    if (state == AppLifecycleState.paused) {
      _wasPaused = true;
      _lastPausedTime = DateTime.now();
      developer.log('App paused', name: 'HomeScreen');
    }
    
    // Only reload if app was actually paused (not just notification shade)
    // and was paused for more than 500ms (to avoid quick app switches)
    if (state == AppLifecycleState.resumed && _wasPaused) {
      final pauseDuration = _lastPausedTime != null 
          ? DateTime.now().difference(_lastPausedTime!).inMilliseconds 
          : 1000;
      
      if (pauseDuration > 500) {
        developer.log('App resumed after ${pauseDuration}ms - reloading tasks', name: 'HomeScreen');
        
        // Small delay to ensure any in-flight database operations complete
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            ref.invalidate(taskListProvider);
            developer.log('Provider invalidated - tasks reloading', name: 'HomeScreen');
          }
        });
        
        // Check for pending reschedule action from notification
        _checkPendingRescheduleAction();
      } else {
        developer.log('App resumed quickly ($pauseDuration ms) - skipping reload', name: 'HomeScreen');
      }
      
      _wasPaused = false;
      _lastPausedTime = null;
    }
  }

  void _onScroll() {
    final isScrolled = _scrollController.offset > 0;
    if (isScrolled != _isScrolled) {
      setState(() {
        _isScrolled = isScrolled;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleSearch() {
    setState(() {
      _isSearchActive = !_isSearchActive;
    });
    if (!_isSearchActive) {
      // Clear search when closing
      // ref.read(searchQueryProvider.notifier).state = const SearchQuery();
      // Keep query or clear? User might want to toggle back.
      // Usually closing search clears it.
      ref.read(searchQueryProvider.notifier).state = SearchQuery();
    }
  }

  Future<void> _openQuickAdd() async {
    final task = await QuickAddSheet.show(context);

    if (task != null && mounted) {
      ref.read(taskListProvider).addTask(task);
    }
  }

  Future<void> _openFullAddTask() async {
    final task = await Navigator.push<Task>(
      context,
      SmoothPageRoute(page: const AddTaskScreen()),
    );

    if (task != null && mounted) {
      ref.read(taskListProvider).addTask(task);
    }
  }

  Future<void> _onToggleTask(String id) async {
    final nextTask = await ref.read(taskListProvider).toggleComplete(id);
    
    if (nextTask != null && mounted && nextTask.dueDate != null) {
      final dateStr = DateFormat('MMM d').format(nextTask.dueDate!);
      
      // Clear previous snackbars to prevent stacking
      ScaffoldMessenger.of(context).clearSnackBars();
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.repeat, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Text('Next occurrence: $dateStr'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          backgroundColor: const Color(0xFF333333),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      );
    }
  }

  void _onDeleteTask(String id) {
    // Just delete, no notification/undo as per user request
    ref.read(taskListProvider).removeTask(id);
  }
  
  void _openFilterScreen() {
    Navigator.push(
      context,
      SmoothPageRoute(page: const FilterScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Check if we have active filters to decide which view to show
    final filter = ref.watch(taskFilterProvider);
    final isDefaultFilter = !filter.hasFilters && filter.sortOption == SortOption.createdDesc;
    
    // Handle back button to close search
    return PopScope(
      canPop: !_isSearchActive,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _toggleSearch();
      },
      child: Scaffold(
        backgroundColor: HomeColors.background(context),
        extendBodyBehindAppBar: true,
        appBar: _buildAppBar(context, filter),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
             final isSearch = child.key == const ValueKey('search');
             final offset = isSearch ? const Offset(0.0, 0.05) : const Offset(0.0, 0.05); // Slight vertical movement
             
             // Define separate fade and slide animations
             final fadeAnimation = CurvedAnimation(
               parent: animation, 
               curve: const Interval(0.0, 1.0),
             );
             
             final slideAnimation = Tween<Offset>(
               begin: offset,
               end: Offset.zero,
             ).animate(CurvedAnimation(
               parent: animation,
               curve: isSearch ? Curves.easeOutCubic : Curves.easeInCubic,
             ));
             
             return FadeTransition(
               opacity: fadeAnimation,
               child: SlideTransition(
                 position: slideAnimation,
                 child: child,
               ),
             );
          },
          child: _isSearchActive 
            ? const Padding(
                key: ValueKey('search'),
                padding: EdgeInsets.only(top: kToolbarHeight + 40),
                child: SearchResultsList(),
              )
            : KeyedSubtree(
                key: ValueKey(isDefaultFilter ? 'default' : 'filtered'),
                child: _buildBody(context, filter, isDefaultFilter),
              ),
        ),
        floatingActionButton: !_isSearchActive ? _buildFAB(context) : null,
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, TaskFilter filter) {
    // Use optimized provider for filter count to minimize rebuilds
    final activeCount = ref.watch(activeFilterCountProvider);
    
    return AppBar(
      backgroundColor: _isScrolled || _isSearchActive
          ? HomeColors.background(context).withValues(alpha: 0.95)
          : Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: HomeSpacing.lg,
      // If search is active, show SearchBarWidget as title
      title: _isSearchActive
          ? SearchBarWidget(
              onCancel: _toggleSearch,
              isExpanded: true,
            )
            : AnimatedOpacity(
              duration: HomeDurations.normal,
              opacity: 1.0, 
              child: GestureDetector(
                onTap: () {
                  _scrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOutCubic,
                  );
                },
                child: Text(
                  'Consistent',
                  style: HomeTypography.appBarTitle.copyWith(
                    color: HomeColors.textPrimary(context),
                  ),
                ),
              ),
            ),
      actions: _isSearchActive 
          ? [] // No actions when search is active (cancel is in search bar)
          : [
              // Search Button
              IconButton(
                onPressed: _toggleSearch,
                tooltip: 'Search tasks',
                icon: Icon(
                  Icons.search,
                  color: HomeColors.textPrimary(context),
                  size: 28,
                ),
              ),
              
              // Calendar Button
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    SmoothPageRoute(page: const CalendarScreen()),
                  );
                },
                tooltip: 'Calendar view',
                icon: Icon(
                  Icons.calendar_month_outlined,
                  color: HomeColors.textPrimary(context),
                  size: 28,
                ),
              ),
              
              // Filter Button
              Stack(
                alignment: Alignment.topRight,
                children: [
                  IconButton(
                    onPressed: _openFilterScreen,
                    tooltip: 'Filter tasks',
                    icon: Icon(
                      activeCount > 0 ? Icons.filter_list_alt : Icons.filter_list,
                      color: activeCount > 0 
                          ? HomeColors.primary 
                          : HomeColors.textPrimary(context),
                      size: 28,
                    ),
                  ),
                  if (activeCount > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, animation) {
                          return ScaleTransition(
                            scale: animation,
                            child: FadeTransition(opacity: animation, child: child),
                          );
                        },
                        child: Container(
                          key: ValueKey<int>(activeCount),
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: HomeColors.primary,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 16,
                            minHeight: 16,
                          ),
                          child: Text(
                            '$activeCount',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              
              // Settings Button
              IconButton(
                onPressed: () {
                   Navigator.push(
                    context,
                    SmoothPageRoute(page: const SettingsScreen()),
                  );
                },
                tooltip: 'Settings',
                icon: Icon(
                  Icons.settings_outlined,
                  color: HomeColors.textPrimary(context),
                  size: 28,
                ),
              ),
              const SizedBox(width: HomeSpacing.sm), // Spacer
              
              // Recurring Tasks Button (Replacing menu)
              IconButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    SmoothPageRoute(page: const RecurringTasksScreen()),
                  );
                },
                icon: Icon(
                  Icons.repeat_rounded,
                  color: HomeColors.textPrimary(context),
                  size: 28,
                ),
                tooltip: 'Recurring Tasks',
              ),
              const SizedBox(width: HomeSpacing.sm),
            ],
    );
  }

  Widget _buildBody(BuildContext context, TaskFilter filter, bool isDefaultFilter) {
    if (isDefaultFilter) {
      // Each section watches its own data with ref.watch.select()
      // No need to pass state - prevents cascading rebuilds
      return _buildGroupedTaskList(context);
    } else {
      final filteredTasks = ref.watch(filteredTaskListProvider);
      
      if (filteredTasks.isEmpty) {
        // Show empty state for "No matches found"
        return Center(
          child: EmptyStateWidget.filteredNoResults(
            onActionTap: () {
              ref.read(taskFilterProvider.notifier).clearAllFilters();
            },
          ),
        );
      }
      
      return _buildFilteredTaskList(context, filteredTasks);
    }
  }

  Widget _buildGroupedTaskList(BuildContext context) {
    // Use granular selectors to only rebuild when specific sections change
    // This prevents cascading rebuilds when completing/uncompleting tasks
    
    final selectedProjectId = ref.watch(selectedProjectProvider);
    
    // Each selector only triggers rebuild when its specific list changes
    final todayTasks = ref.watch(
      taskListProvider.select((notifier) {
        final tasks = notifier.state.todayTasks;
        if (selectedProjectId == null) return tasks;
        return tasks.where((t) => t.projectId == selectedProjectId).toList();
      })
    );
    
    final upcomingTasks = ref.watch(
      taskListProvider.select((notifier) {
        final tasks = notifier.state.upcomingTasks;
        if (selectedProjectId == null) return tasks;
        return tasks.where((t) => t.projectId == selectedProjectId).toList();
      })
    );
    
    final completedTasks = ref.watch(
      taskListProvider.select((notifier) {
        final tasks = notifier.state.completedTasks;
        if (selectedProjectId == null) return tasks;
        return tasks.where((t) => t.projectId == selectedProjectId).toList();
      })
    );
    
    int currentStaggerIndex = 0;

    return RefreshIndicator(
      color: HomeColors.primary,
      backgroundColor: HomeColors.background(context),
      onRefresh: () async {
        await Future.delayed(const Duration(milliseconds: 500));
        setState(() {});
      },
      child: CustomScrollView(
        controller: _scrollController,
        cacheExtent: 500, // Pre-render items outside viewport for smoother scrolling
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.of(context).padding.top + 60),
          ),
          
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ProjectFilterBar(),
            ),
          ),

          if (todayTasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: SectionHeader(title: 'Today', count: todayTasks.length),
            ),
            _buildTaskSliver(todayTasks, startIndex: currentStaggerIndex),
            SliverToBoxAdapter(
              child: Builder(builder: (_) {
                currentStaggerIndex += todayTasks.length;
                return const SizedBox.shrink();
              }),
            ),
          ],

          if (upcomingTasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: SectionHeader(title: 'Upcoming', count: upcomingTasks.length),
            ),
            _buildTaskSliver(upcomingTasks, startIndex: currentStaggerIndex),
            SliverToBoxAdapter(
              child: Builder(builder: (_) {
                currentStaggerIndex += upcomingTasks.length;
                return const SizedBox.shrink();
              }),
            ),
          ],

          if (completedTasks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: SectionHeader(title: 'Completed', count: completedTasks.length),
            ),
            _buildTaskSliver(completedTasks.take(5).toList(), startIndex: currentStaggerIndex),
            
            if (completedTasks.length > 5)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        SmoothPageRoute(page: const CompletedTasksScreen()),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('See All History'),
                          const SizedBox(width: 4),
                          Icon(Icons.arrow_forward_rounded, size: 16, color: Theme.of(context).primaryColor),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],

          if (todayTasks.isEmpty && upcomingTasks.isEmpty && completedTasks.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateWidget.noTasks(onActionTap: _openQuickAdd),
            )
          else if (todayTasks.isEmpty && upcomingTasks.isEmpty && completedTasks.isNotEmpty)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyStateWidget.todayComplete(),
            ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  Widget _buildFilteredTaskList(BuildContext context, List<Task> tasks) {
    return RefreshIndicator(
      color: HomeColors.primary,
      backgroundColor: HomeColors.background(context),
      onRefresh: () async {
        await Future.delayed(const Duration(milliseconds: 500));
        setState(() {});
      },
      child: CustomScrollView(
        controller: _scrollController,
        cacheExtent: 500, // Pre-render items outside viewport for smoother scrolling
        physics: const BouncingScrollPhysics(
           parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverToBoxAdapter(
            child: SizedBox(height: MediaQuery.of(context).padding.top + 60),
          ),
          
          // Project Filter Bar (keep visible even when filters are active)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ProjectFilterBar(),
            ),
          ),
          
          // Filter Chips
          const SliverToBoxAdapter(
            child: FilterChipBar(),
          ),
          
          const SliverToBoxAdapter(
             child: SizedBox(height: 16),
          ),

          _buildTaskSliver(tasks),

          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskSliver(List<Task> tasks, {int startIndex = 0}) {
    return SliverPadding(
      padding: HomeSpacing.screenPadding,
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            final task = tasks[index];
            return AppearingTaskWidget(
              key: ValueKey(task.id), // Important for correct animation on list updates
              index: startIndex + index, // Continuous stagger index
              child: TaskItem(
                task: task,
                onToggle: () => _onToggleTask(task.id),
                onDelete: () => _onDeleteTask(task.id),
                onTap: () => openTaskDetails(context, task),
              ),
            );
          },
          childCount: tasks.length,
        ),
      ),
    );
  }

  Widget _buildFAB(BuildContext context) {
    return AnimatedFloatingActionButton(
      onPressed: _openQuickAdd,
      onLongPress: _openFullAddTask,
      backgroundColor: HomeColors.primary,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add_rounded, size: 32),
      tooltip: 'Tap to quick add, hold for detailed form',
    );
  }


}
