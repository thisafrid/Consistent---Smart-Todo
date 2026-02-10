import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:intl/intl.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../models/task.dart';
import '../../providers/task_list_provider.dart';
import '../../providers/calendar_color_provider.dart';
import '../../providers/calendar_settings_provider.dart';
import '../../services/calendar/calendar_color_service.dart';
import '../quick_add/quick_add_sheet.dart';
import 'calendar_theme.dart';

/// Calendar view types
enum CalendarViewType { month, week, day }

/// Provider for the selected date on the calendar
final selectedCalendarDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

/// Provider for the current calendar view type
final calendarViewTypeProvider = StateProvider<CalendarViewType>((ref) => CalendarViewType.month);

/// Provider for the focused day (controls which month/week is displayed)
final focusedDayProvider = StateProvider<DateTime>((ref) => DateTime.now());

/// Main Calendar Screen with Month/Week/Day views
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> 
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final CalendarFormat _calendarFormat = CalendarFormat.month;
  
  // Gesture tracking for two-finger swipes
  final Set<int> _activePointers = {};
  Offset? _gestureStartPosition;
  bool _gestureInProgress = false;

  @override
  void initState() {
    super.initState();
    // Initialize TabController immediately (prevents late init error)
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    // Load saved view and update controller
    _loadSavedView();
  }

  Future<void> _loadSavedView() async {
    // Load saved view preference from Hive
    final box = await Hive.openBox('preferences');
    final savedViewIndex = box.get('calendar_view', defaultValue: 0) as int;
    final clampedIndex = savedViewIndex.clamp(0, 2);
    
    // Update tab controller to saved index
    if (mounted && _tabController.index != clampedIndex) {
      _tabController.index = clampedIndex;
      
      // Set initial view type in provider
      ref.read(calendarViewTypeProvider.notifier).state = 
        CalendarViewType.values[clampedIndex];
    }
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      final viewType = CalendarViewType.values[_tabController.index];
      ref.read(calendarViewTypeProvider.notifier).state = viewType;
      _saveViewPreference(_tabController.index);
      HapticFeedback.selectionClick();
    }
  }

  Future<void> _saveViewPreference(int index) async {
    final box = await Hive.openBox('preferences');
    await box.put('calendar_view', index);
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _goToToday() {
    final today = DateTime.now();
    ref.read(focusedDayProvider.notifier).state = today;
    ref.read(selectedCalendarDateProvider.notifier).state = today;
    HapticFeedback.lightImpact();
  }

  Future<void> _addTaskForDate(DateTime date) async {
    final task = await QuickAddSheet.show(
      context,
      initialDate: date,
    );
    if (task != null && mounted) {
      ref.read(taskListProvider).addTask(task);
      HapticFeedback.mediumImpact();
    }
  }

  Future<void> _addTaskAtTime(DateTime date, TimeOfDay time) async {
    final task = await QuickAddSheet.show(
      context,
      initialDate: date,
      initialTime: time,
    );
    if (task != null && mounted) {
      ref.read(taskListProvider).addTask(task);
      HapticFeedback.mediumImpact();
    }
  }

  void _switchView(int direction) {
    // direction: -1 = zoom out (larger view), +1 = zoom in (smaller view)
    final currentIndex = _tabController.index;
    final newIndex = (currentIndex + direction).clamp(0, 2);
    
    if (newIndex != currentIndex) {
      _tabController.animateTo(newIndex);
      HapticFeedback.mediumImpact();
    }
  }

  /// Get task color based on current color mode
  Color _getTaskColor(Task task) {
    final colorMode = ref.read(calendarColorModeProvider);
    // Note: Project lookup would be needed for project mode
    // For now, passing null - will be enhanced when project provider is available
    return CalendarColorService.getTaskColor(
      task,
      colorMode,
      project: null,
    );
  }

  void _nextPeriod() {
    final viewType = ref.read(calendarViewTypeProvider);
    final current = ref.read(focusedDayProvider);
    DateTime next;
    
    if (viewType == CalendarViewType.month) {
      next = DateTime(current.year, current.month + 1, 1);
    } else if (viewType == CalendarViewType.week) {
      next = current.add(const Duration(days: 7));
    } else {
      next = current.add(const Duration(days: 1));
    }
    
    ref.read(focusedDayProvider.notifier).state = next;
    HapticFeedback.lightImpact();
  }

  void _previousPeriod() {
    final viewType = ref.read(calendarViewTypeProvider);
    final current = ref.read(focusedDayProvider);
    DateTime prev;
    
    if (viewType == CalendarViewType.month) {
      prev = DateTime(current.year, current.month - 1, 1);
    } else if (viewType == CalendarViewType.week) {
      prev = current.subtract(const Duration(days: 7));
    } else {
      prev = current.subtract(const Duration(days: 1));
    }
    
    ref.read(focusedDayProvider.notifier).state = prev;
    HapticFeedback.lightImpact();
  }

  Future<void> _showDatePicker() async {
    final current = ref.read(focusedDayProvider);
    final selected = ref.read(selectedCalendarDateProvider);
    
    final picked = await showDatePicker(
      context: context,
      initialDate: selected,
      firstDate: DateTime.utc(2020, 1, 1),
      lastDate: DateTime.utc(2030, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: CalendarColors.primary,
            ),
          ),
          child: child!,
        );
      },
    );
    
    if (picked != null) {
      ref.read(focusedDayProvider.notifier).state = picked;
      ref.read(selectedCalendarDateProvider.notifier).state = picked;
      HapticFeedback.mediumImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedCalendarDateProvider);
    final focusedDay = ref.watch(focusedDayProvider);
    final viewType = ref.watch(calendarViewTypeProvider);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): _nextPeriod,
        const SingleActivator(LogicalKeyboardKey.arrowLeft): _previousPeriod,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: CalendarColors.background(context),
          appBar: _buildAppBar(context, focusedDay),
      body: Listener(
        onPointerDown: (event) {
          _activePointers.add(event.pointer);
          if (_activePointers.length == 2 && _gestureStartPosition == null) {
            _gestureStartPosition = event.position;
            _gestureInProgress = false;
          }
        },
        onPointerMove: (event) {
          if (_activePointers.length == 2 && 
              _gestureStartPosition != null && 
              !_gestureInProgress) {
            final deltaY = event.position.dy - _gestureStartPosition!.dy;
            const threshold = 80.0; // pixels
            
            if (deltaY.abs() > threshold) {
              setState(() {
                _gestureInProgress = true;
              });
              
              if (deltaY < 0) {
                // Swipe up → Zoom out (Day → Week → Month)
                _switchView(-1);
              } else {
                // Swipe down → Zoom in (Month → Week → Day)
                _switchView(1);
              }
            }
          }
        },
        onPointerUp: (event) {
          _activePointers.remove(event.pointer);
          if (_activePointers.isEmpty) {
            _gestureStartPosition = null;
            _gestureInProgress = false;
          }
        },
        onPointerCancel: (event) {
          _activePointers.remove(event.pointer);
          if (_activePointers.isEmpty) {
            _gestureStartPosition = null;
            _gestureInProgress = false;
          }
        },
        child: Column(
          children: [
            // View switcher tabs
            _buildViewSwitcher(context),
            
            // Calendar content
            Expanded(
              child: AnimatedSwitcher(
                duration: CalendarDurations.viewSwitch,
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                child: _buildCalendarView(context, viewType, selectedDate, focusedDay),
              ),
            ),
          ],
        ),
      ),
        floatingActionButton: FloatingActionButton(
          onPressed: () => _addTaskForDate(selectedDate),
          backgroundColor: CalendarColors.primary,
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
        ),
      ),
    ),
  );
}

  PreferredSizeWidget _buildAppBar(BuildContext context, DateTime focusedDay) {
    final monthYear = DateFormat('MMMM yyyy').format(focusedDay);
    
    return AppBar(
      backgroundColor: CalendarColors.background(context),
      elevation: 0,
      scrolledUnderElevation: 0,
      leading: IconButton(
        onPressed: () => Navigator.of(context).pop(),
        icon: Icon(
          Icons.arrow_back_rounded,
          color: CalendarColors.textPrimary(context),
        ),
      ),
      title: Expanded(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed: _previousPeriod,
              icon: Icon(
                Icons.chevron_left_rounded,
                color: CalendarColors.textSecondary(context),
              ),
              splashRadius: 20,
            ),
            Flexible(
              child: InkWell(
                onTap: _showDatePicker,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          monthYear,
                          style: CalendarTypography.monthHeader.copyWith(
                            color: CalendarColors.textPrimary(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_drop_down_rounded,
                        color: CalendarColors.textSecondary(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: _nextPeriod,
              icon: Icon(
                Icons.chevron_right_rounded,
                color: CalendarColors.textSecondary(context),
              ),
              splashRadius: 20,
            ),
          ],
        ),
      ),
      centerTitle: true,
      actions: [
        // Today button
        TextButton.icon(
          onPressed: _goToToday,
          icon: Icon(
            Icons.today_rounded,
            size: 18,
            color: CalendarColors.primary,
          ),
          label: Text(
            'Today',
            style: TextStyle(
              color: CalendarColors.primary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildViewSwitcher(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: CalendarColors.surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: CalendarColors.textMuted(context).withValues(alpha: 0.2),
        ),
      ),
      child: TabBar(
        controller: _tabController,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        indicator: BoxDecoration(
          color: CalendarColors.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        labelColor: Colors.white,
        unselectedLabelColor: CalendarColors.textSecondary(context),
        labelStyle: CalendarTypography.viewSwitchLabel,
        unselectedLabelStyle: CalendarTypography.viewSwitchLabel,
        tabs: const [
          Tab(text: 'Month'),
          Tab(text: 'Week'),
          Tab(text: 'Day'),
        ],
      ),
    );
  }

  Widget _buildCalendarView(
    BuildContext context,
    CalendarViewType viewType,
    DateTime selectedDate,
    DateTime focusedDay,
  ) {
    switch (viewType) {
      case CalendarViewType.month:
        return _MonthView(
          key: const ValueKey('month'),
          selectedDate: selectedDate,
          focusedDay: focusedDay,
          onDaySelected: _onDaySelected,
          onPageChanged: _onPageChanged,
        );
      case CalendarViewType.week:
        return _WeekView(
          key: const ValueKey('week'),
          selectedDate: selectedDate,
          focusedDay: focusedDay,
          onDaySelected: _onDaySelected,
          onTaskTap: _onTaskTap,
        );
      case CalendarViewType.day:
        return _DayView(
          key: const ValueKey('day'),
          selectedDate: selectedDate,
          onTaskTap: _onTaskTap,
          onDaySelected: _onDaySelected,
          onAddTaskAtTime: _addTaskAtTime,
        );
    }
  }

  void _onDaySelected(DateTime selectedDay, DateTime focusedDay) {
    ref.read(selectedCalendarDateProvider.notifier).state = selectedDay;
    ref.read(focusedDayProvider.notifier).state = focusedDay;
    HapticFeedback.selectionClick();
  }

  void _onPageChanged(DateTime focusedDay) {
    ref.read(focusedDayProvider.notifier).state = focusedDay;
  }

  void _onTaskTap(Task task) {
    // Navigate to task details - we'll implement this navigation later
    // For now just show a snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Task: ${task.title}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

/// Enhanced Month View with task chips and selected day panel
class _MonthView extends ConsumerWidget {
  final DateTime selectedDate;
  final DateTime focusedDay;
  final void Function(DateTime, DateTime) onDaySelected;
  final void Function(DateTime) onPageChanged;

  const _MonthView({
    super.key,
    required this.selectedDate,
    required this.focusedDay,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Optimized: Use map for O(1) lookup
    final tasksMap = ref.watch(calendarTasksMapProvider);
    
    // Get tasks for selected day
    final normalizedSelectedDate = DateTime(selectedDate.year, selectedDate.month, selectedDate.day);
    final selectedDayTasks = tasksMap[normalizedSelectedDate] ?? [];
    
    return Column(
      children: [
        // Calendar Grid
        Expanded(
          flex: 3,
          child: TableCalendar<Task>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: focusedDay,
            selectedDayPredicate: (day) => isSameDay(selectedDate, day),
            calendarFormat: CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.monday,
            headerVisible: false,
            daysOfWeekHeight: 32,
            rowHeight: 80, // Increased for task chips
            
            // Event loader - optimized
            eventLoader: (day) {
              final normalizedDay = DateTime(day.year, day.month, day.day);
              return tasksMap[normalizedDay] ?? [];
            },
            
            // Callbacks
            onDaySelected: onDaySelected,
            onPageChanged: onPageChanged,
            
            // Days of week styling
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: CalendarTypography.weekdayLabel.copyWith(
                color: CalendarColors.textSecondary(context),
              ),
              weekendStyle: CalendarTypography.weekdayLabel.copyWith(
                color: CalendarColors.weekend(context),
              ),
            ),
            
            // Hide default styling - use custom builders
            calendarStyle: CalendarStyle(
              cellMargin: const EdgeInsets.all(2),
              outsideDaysVisible: true,
              markersMaxCount: 0, // Hide default markers
              todayDecoration: const BoxDecoration(), // Override - custom builder handles it
              selectedDecoration: const BoxDecoration(),
              defaultDecoration: const BoxDecoration(),
              weekendDecoration: const BoxDecoration(),
              outsideDecoration: const BoxDecoration(),
              todayTextStyle: const TextStyle(fontSize: 0), // Hide - custom builder
              selectedTextStyle: const TextStyle(fontSize: 0),
              defaultTextStyle: const TextStyle(fontSize: 0),
              weekendTextStyle: const TextStyle(fontSize: 0),
              outsideTextStyle: const TextStyle(fontSize: 0),
            ),
            
            // Custom day cell builder
            calendarBuilders: CalendarBuilders(
              defaultBuilder: (context, day, focusedDay) {
                final normalizedDay = DateTime(day.year, day.month, day.day);
                return _buildDayCell(context, day, false, false, tasksMap[normalizedDay] ?? []);
              },
              todayBuilder: (context, day, focusedDay) {
                final normalizedDay = DateTime(day.year, day.month, day.day);
                return _buildDayCell(context, day, true, isSameDay(day, selectedDate), tasksMap[normalizedDay] ?? []);
              },
              selectedBuilder: (context, day, focusedDay) {
                final normalizedDay = DateTime(day.year, day.month, day.day);
                return _buildDayCell(context, day, isSameDay(day, DateTime.now()), true, tasksMap[normalizedDay] ?? []);
              },
              outsideBuilder: (context, day, focusedDay) {
                final normalizedDay = DateTime(day.year, day.month, day.day);
                return _buildOutsideDayCell(context, day, tasksMap[normalizedDay] ?? []);
              },
            ),
          ),
        ),
        
        // Selected Day Panel
        _SelectedDayPanel(
          selectedDate: selectedDate,
          tasks: selectedDayTasks,
        ),
      ],
    );
  }

  Widget _buildDayCell(BuildContext context, DateTime day, bool isToday, bool isSelected, List<Task> dayTasks) {
    // Sort logic moved here to avoid modifying the map list directly
    final sortedTasks = List<Task>.from(dayTasks)
      ..sort((a, b) => b.priority.index.compareTo(a.priority.index));
    
    final isWeekend = day.weekday == DateTime.saturday || day.weekday == DateTime.sunday;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 2), // More spacing between cells
      decoration: BoxDecoration(
        color: isSelected 
          ? CalendarColors.primary.withValues(alpha: 0.08)
          : null,
        borderRadius: BorderRadius.circular(10),
        border: isSelected 
          ? Border.all(color: CalendarColors.primary, width: 1.5)
          : Border.all(color: Colors.transparent, width: 1.5), // Transparent border to keep size consistent
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date number
          Center( // Center the date number
            child: Container(
              margin: const EdgeInsets.only(top: 4),
              width: 26, // Slightly larger
              height: 26,
              decoration: BoxDecoration(
                color: isToday ? CalendarColors.primary : null,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                    color: isToday 
                      ? Colors.white 
                      : isWeekend 
                        ? CalendarColors.weekend(context)
                        : CalendarColors.textPrimary(context),
                  ),
                ),
              ),
            ),
          ),
          
          // Task chips
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(2, 0, 2, 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end, // Push chips to bottom
                mainAxisSize: MainAxisSize.min, // Don't expand to fill
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (sortedTasks.isNotEmpty)
                    _buildTaskChip(context, sortedTasks[0]),
                  if (sortedTasks.length > 1)
                    _buildTaskChip(context, sortedTasks[1]),
                  if (sortedTasks.length > 2)
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Text(
                        '+${sortedTasks.length - 2}',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: CalendarColors.primary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOutsideDayCell(BuildContext context, DateTime day, List<Task> dayTasks) {
    // dayTasks is already filtered from map lookup
    
    return Container(
      margin: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center, // Center aligned
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5), // Align with regular cells
            width: 26,
            height: 26,
            child: Center(
              child: Text(
                '${day.day}',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: CalendarColors.outsideMonth(context),
                ),
              ),
            ),
          ),
          if (dayTasks.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: CalendarColors.outsideMonth(context).withValues(alpha: 0.5),
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTaskChip(BuildContext context, Task task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
      decoration: BoxDecoration(
        color: task.priorityColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(3),
        border: Border(
           left: BorderSide(color: task.priorityColor, width: 2),
           top: BorderSide.none,
           right: BorderSide.none,
           bottom: BorderSide.none,
        ),
      ),
      child: Text(
        task.title,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w500,
          color: CalendarColors.textPrimary(context),
          height: 1.1,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// Selected Day Panel - shows tasks for the currently selected day
class _SelectedDayPanel extends StatelessWidget {
  final DateTime selectedDate;
  final List<Task> tasks;

  const _SelectedDayPanel({
    required this.selectedDate,
    required this.tasks,
  });

  @override
  Widget build(BuildContext context) {
    final isToday = isSameDay(selectedDate, DateTime.now());
    final dateLabel = isToday 
      ? 'Today' 
      : DateFormat('EEEE, MMMM d').format(selectedDate);
    
    return Container(
      // Allow flexible height but constrain max to avoid taking too much space
      constraints: const BoxConstraints(minHeight: 140, maxHeight: 240),
      decoration: BoxDecoration(
        color: CalendarColors.surface(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              width: 32,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: CalendarColors.textPrimary(context),
                      ),
                    ),
                    if (tasks.isNotEmpty)
                      Text(
                         '${tasks.length} tasks',
                         style: TextStyle(
                           fontSize: 13,
                           color: CalendarColors.textSecondary(context),
                           fontWeight: FontWeight.w500,
                         ),
                      ),
                  ],
                ),
                
                // Add button for specific date? 
                // FAB is better because it floats.
              ],
            ),
          ),
          
          // Task list
          Flexible(
            child: tasks.isEmpty 
              ? _buildEmptyState(context)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 80), // Important: Bottom padding for FAB
                  shrinkWrap: true,
                  itemCount: tasks.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) => _buildTaskItem(context, tasks[index]),
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline,
            size: 20,
            color: CalendarColors.textMuted(context),
          ),
          const SizedBox(width: 8),
          Text(
            'No tasks for this day',
            style: TextStyle(
              fontSize: 14,
              color: CalendarColors.textMuted(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskItem(BuildContext context, Task task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark 
          ? Colors.white.withValues(alpha: 0.05)
          : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border(
          left: BorderSide(
            color: task.priorityColor,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          // Checkbox placeholder
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: task.isCompleted 
                  ? Colors.green.shade400 
                  : CalendarColors.textMuted(context),
                width: 2,
              ),
              color: task.isCompleted ? Colors.green.shade400 : null,
            ),
            child: task.isCompleted 
              ? const Icon(Icons.check, size: 14, color: Colors.white)
              : null,
          ),
          const SizedBox(width: 12),
          
          // Task title
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: task.isCompleted 
                      ? CalendarColors.textMuted(context)
                      : CalendarColors.textPrimary(context),
                    decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (task.dueTime != null)
                  Text(
                    _formatTime(task.dueTime!),
                    style: TextStyle(
                      fontSize: 12,
                      color: CalendarColors.textSecondary(context),
                    ),
                  ),
              ],
            ),
          ),
          
          // Priority indicator
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: task.priorityColor,
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}

/// Enhanced Week View with hourly timeline and all-day tasks
class _WeekView extends ConsumerStatefulWidget {
  final DateTime selectedDate;
  final DateTime focusedDay;
  final void Function(DateTime, DateTime) onDaySelected;
  final void Function(Task) onTaskTap;

  const _WeekView({
    super.key,
    required this.selectedDate,
    required this.focusedDay,
    required this.onDaySelected,
    required this.onTaskTap,
  });

  @override
  ConsumerState<_WeekView> createState() => _WeekViewState();
}

class _WeekViewState extends ConsumerState<_WeekView> {
  Task? _draggingTask;

  @override
  Widget build(BuildContext context) {
    // Optimized: Use map
    final tasksMap = ref.watch(calendarTasksMapProvider);
    
    // Get the week containing focusedDay (Monday start)
    final weekStart = widget.focusedDay.subtract(Duration(days: widget.focusedDay.weekday - 1));
    final weekDays = List.generate(7, (i) => weekStart.add(Duration(days: i)));
    
    // Separate all-day tasks (no time) from timed tasks
    final allDayTasksByDay = <int, List<Task>>{};
    final timedTasksByDay = <int, List<Task>>{};
    
    for (int i = 0; i < weekDays.length; i++) {
      final day = weekDays[i];
      final normalizedDay = DateTime(day.year, day.month, day.day);
      final dayTasks = tasksMap[normalizedDay] ?? [];
      
      allDayTasksByDay[i] = dayTasks.where((t) => t.dueTime == null).toList();
      timedTasksByDay[i] = dayTasks.where((t) => t.dueTime != null).toList();
    }
    
    final hasAnyAllDayTasks = allDayTasksByDay.values.any((list) => list.isNotEmpty);
    
    return Stack(
      children: [
        Column(
          children: [
            // Week day headers with date
            _buildWeekHeader(context, weekDays),
            
            // All-day tasks section (if any exist)
            if (hasAnyAllDayTasks)
              _buildAllDaySection(context, weekDays, allDayTasksByDay),
            
            // Hourly timeline
            Expanded(
              child: SingleChildScrollView(
                child: _buildTimeline(context, weekDays, timedTasksByDay),
              ),
            ),
          ],
        ),
        
        if (!hasAnyAllDayTasks && timedTasksByDay.values.every((l) => l.isEmpty))
          const _EmptyStateOverlay(message: 'Your week is wide open!'),
      ],
    );
  }

  Widget _buildWeekHeader(BuildContext context, List<DateTime> weekDays) {
    final now = DateTime.now();
    
    return Container(
      height: 56, // Slightly taller for day + date
      decoration: BoxDecoration(
        color: CalendarColors.surface(context),
        border: Border(
          bottom: BorderSide(
            color: CalendarColors.timelineGrid(context),
          ),
        ),
      ),
      child: Row(
        children: [
          // Time column spacer
          SizedBox(width: CalendarSizing.timeColumnWidth),
          
          // Day columns
          ...weekDays.map((day) {
            final isToday = isSameDay(day, now);
            final isSelected = isSameDay(day, widget.selectedDate);
            
            return Expanded(
              child: GestureDetector(
                onTap: () => widget.onDaySelected(day, widget.focusedDay),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected 
                      ? CalendarColors.primary.withValues(alpha: 0.08)
                      : null,
                    border: Border(
                      left: BorderSide(
                        color: CalendarColors.timelineGrid(context),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      // Day name (Mon, Tue, etc.)
                      Text(
                        DateFormat('E').format(day).substring(0, 3),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: isToday 
                            ? CalendarColors.primary
                            : CalendarColors.textSecondary(context),
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Date number in circle
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: isToday 
                            ? CalendarColors.primary
                            : null,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Text(
                            '${day.day}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                              color: isToday 
                                ? Colors.white
                                : CalendarColors.textPrimary(context),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAllDaySection(BuildContext context, List<DateTime> weekDays, Map<int, List<Task>> allDayTasksByDay) {
    // Calculate max tasks in any column to set height
    int maxTasks = 1;
    for (final tasks in allDayTasksByDay.values) {
      if (tasks.length > maxTasks) maxTasks = tasks.length;
    }
    final sectionHeight = (maxTasks * 24.0 + 16).clamp(40.0, 80.0);
    
    return Container(
      height: sectionHeight,
      decoration: BoxDecoration(
        color: CalendarColors.surface(context).withValues(alpha: 0.5),
        border: Border(
          bottom: BorderSide(
            color: CalendarColors.timelineGrid(context),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // "All day" label
          SizedBox(
            width: CalendarSizing.timeColumnWidth,
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                'All day',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: CalendarColors.textMuted(context),
                ),
                textAlign: TextAlign.right,
              ),
            ),
          ),
          
          // Task columns for each day
          ...List.generate(weekDays.length, (dayIndex) {
            final tasks = allDayTasksByDay[dayIndex] ?? [];
            
            return Expanded(
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    left: BorderSide(
                      color: CalendarColors.timelineGrid(context),
                      width: 0.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: tasks.take(3).map((task) => _buildAllDayChip(context, task)).toList(),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildAllDayChip(BuildContext context, Task task) {
    return GestureDetector(
      onTap: () => widget.onTaskTap(task),
      child: Container(
        margin: const EdgeInsets.only(bottom: 2),
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        decoration: BoxDecoration(
          color: task.priorityColor.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(3),
          border: Border(
            left: BorderSide(color: task.priorityColor, width: 2),
          ),
        ),
        child: Text(
          task.title,
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w500,
            color: CalendarColors.textPrimary(context),
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }

  Widget _buildTimeline(BuildContext context, List<DateTime> weekDays, Map<int, List<Task>> timedTasksByDay) {
    // Build hours from 6 AM to 11 PM
    final hours = List.generate(18, (i) => i + 6);
    final now = DateTime.now();
    
    return Stack(
      children: [
        // Hour rows with half-hour gridlines
        Column(
          children: hours.map((hour) {
            return Column(
              children: [
                // Full hour row
                Container(
                  height: CalendarSizing.hourRowHeight / 2,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: CalendarColors.timelineGrid(context).withValues(alpha: 0.3),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      // Time label (only at top of hour)
                      SizedBox(
                        width: CalendarSizing.timeColumnWidth,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: Text(
                            _formatHour(hour),
                            style: CalendarTypography.timeLabel.copyWith(
                              color: CalendarColors.textMuted(context),
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      
                      // Day columns with grid lines - Full hour
                      ...weekDays.asMap().entries.map((entry) {
                        final dayIndex = entry.key;
                        final day = entry.value;
                        final isToday = isSameDay(day, now);
                        return Expanded(
                          child: DragTarget<Task>(
                            onWillAcceptWithDetails: (details) => _canDrop(details.data, day, TimeOfDay(hour: hour, minute: 0)),
                            onAcceptWithDetails: (details) async {
                              await _handleDrop(details.data, day, TimeOfDay(hour: hour, minute: 0));
                            },
                            builder: (context, candidateData, rejectedData) {
                              final isHovering = candidateData.isNotEmpty;
                              return Container(
                                decoration: BoxDecoration(
                                  color: isHovering 
                                    ? CalendarColors.primary.withValues(alpha: 0.15)
                                    : isToday 
                                      ? CalendarColors.primary.withValues(alpha: 0.02)
                                      : null,
                                  border: Border(
                                    left: BorderSide(
                                      color: CalendarColors.timelineGrid(context),
                                      width: 0.5,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                // Half-hour row (lighter gridline)
                Container(
                  height: CalendarSizing.hourRowHeight / 2,
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: CalendarColors.timelineGrid(context),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: CalendarSizing.timeColumnWidth),
                      // Day columns - Half hour
                      ...weekDays.asMap().entries.map((entry) {
                        final dayIndex = entry.key;
                        final day = entry.value;
                        final isToday = isSameDay(day, now);
                        return Expanded(
                          child: DragTarget<Task>(
                            onWillAcceptWithDetails: (details) => _canDrop(details.data, day, TimeOfDay(hour: hour, minute: 30)),
                            onAcceptWithDetails: (details) async {
                              await _handleDrop(details.data, day, TimeOfDay(hour: hour, minute: 30));
                            },
                            builder: (context, candidateData, rejectedData) {
                              final isHovering = candidateData.isNotEmpty;
                              return Container(
                                decoration: BoxDecoration(
                                  color: isHovering 
                                    ? CalendarColors.primary.withValues(alpha: 0.15)
                                    : isToday 
                                      ? CalendarColors.primary.withValues(alpha: 0.02)
                                      : null,
                                  border: Border(
                                    left: BorderSide(
                                      color: CalendarColors.timelineGrid(context),
                                      width: 0.5,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        
        // Current time indicator
        if (_isCurrentWeek(weekDays, now))
          _buildCurrentTimeIndicator(context, now, weekDays),
        
        // Tasks positioned on timeline
        ..._buildTaskBlocks(context, weekDays, timedTasksByDay),
      ],
    );
  }

  bool _isCurrentWeek(List<DateTime> weekDays, DateTime now) {
    return weekDays.any((day) => isSameDay(day, now));
  }

  Widget _buildCurrentTimeIndicator(BuildContext context, DateTime now, List<DateTime> weekDays) {
    final dayIndex = weekDays.indexWhere((day) => isSameDay(day, now));
    if (dayIndex < 0) return const SizedBox.shrink();
    
    final hourOffset = now.hour - 6;
    if (hourOffset < 0 || hourOffset >= 18) return const SizedBox.shrink();
    
    final minuteFraction = now.minute / 60;
    final top = (hourOffset + minuteFraction) * CalendarSizing.hourRowHeight;
    
    final dayWidth = (MediaQuery.of(context).size.width - CalendarSizing.timeColumnWidth) / 7;
    final left = CalendarSizing.timeColumnWidth + (dayIndex * dayWidth);
    
    return Positioned(
      top: top,
      left: left - 5,
      child: Row(
        children: [
          // Red dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: CalendarColors.currentTimeLine,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: CalendarColors.currentTimeLine.withValues(alpha: 0.3),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          // Red line across day column
          Container(
            width: dayWidth - 5,
            height: 2,
            decoration: BoxDecoration(
              color: CalendarColors.currentTimeLine,
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildTaskBlocks(BuildContext context, List<DateTime> weekDays, Map<int, List<Task>> timedTasksByDay) {
    final blocks = <Widget>[];
    
    for (int dayIndex = 0; dayIndex < weekDays.length; dayIndex++) {
      final tasks = timedTasksByDay[dayIndex] ?? [];
      
      for (final task in tasks) {
        final block = _buildTaskBlock(context, task, dayIndex, weekDays.length);
        if (block != null) blocks.add(block);
      }
    }
    
    return blocks;
  }

  // Drag-and-drop helper methods for Week View
  bool _canDrop(Task? task, DateTime date, TimeOfDay time) {
    if (task == null) return false;
    if (task.status == TaskStatus.completed) return false;
    return true;
  }

  Future<void> _handleDrop(Task task, DateTime newDate, TimeOfDay newTime) async {
    final updatedTask = task.copyWith(
      dueDate: newDate,
      dueTime: newTime,
    );
    
    await ref.read(taskListProvider).updateTask(updatedTask);
    HapticFeedback.mediumImpact();
    
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Task rescheduled to ${DateFormat('E, MMM d').format(newDate)} at ${_formatDropTime(newTime)}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatDropTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return time.minute == 0 ? '$hour $period' : '$hour:${time.minute.toString().padLeft(2, '0')} $period';
  }

  Widget? _buildTaskBlock(BuildContext context, Task task, int dayIndex, int totalDays) {
    if (task.dueTime == null) return null;
    
    final hour = task.dueTime!.hour;
    final minute = task.dueTime!.minute;
    
    final hourOffset = hour - 6;
    if (hourOffset < 0 || hourOffset >= 18) return null;
    
    final top = (hourOffset + minute / 60) * CalendarSizing.hourRowHeight;
    
    // Calculate block height based on task duration (default 1 hour)
    final durationMinutes = task.estimatedDuration?.inMinutes ?? 60;
    final blockHeight = (durationMinutes / 60) * CalendarSizing.hourRowHeight;
    final clampedHeight = blockHeight.clamp(24.0, CalendarSizing.hourRowHeight * 4);
    
    final dayWidth = (MediaQuery.of(context).size.width - CalendarSizing.timeColumnWidth) / totalDays;
    final left = CalendarSizing.timeColumnWidth + (dayIndex * dayWidth) + 2;
    
    return Positioned(
      top: top,
      left: left,
      child: LongPressDraggable<Task>(
        data: task,
        delay: const Duration(milliseconds: 500),
        hapticFeedbackOnStart: true,
        onDragStarted: () {
          setState(() {
            _draggingTask = task;
          });
          HapticFeedback.mediumImpact();
        },
        onDragEnd: (details) {
          setState(() {
            _draggingTask = null;
          });
        },
        feedback: Material(
          elevation: 8,
          borderRadius: BorderRadius.circular(6),
          child: Opacity(
            opacity: 0.9,
            child: Container(
              width: dayWidth - 4,
              height: clampedHeight,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: task.priorityColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
                border: Border(
                  left: BorderSide(
                    color: task.priorityColor,
                    width: 3,
                  ),
                ),
              ),
              child: Text(
                task.title,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: Colors.black87,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
        childWhenDragging: Opacity(
          opacity: 0.3,
          child: Container(
            width: dayWidth - 4,
            height: clampedHeight,
            decoration: BoxDecoration(
              color: task.priorityColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: task.priorityColor.withValues(alpha: 0.3),
                width: 1,
              ),
            ),
          ),
        ),
        child: GestureDetector(
          onTap: () => widget.onTaskTap(task),
          child: Container(
            width: dayWidth - 4,
            height: clampedHeight,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: task.priorityColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
              border: Border(
                left: BorderSide(
                  color: task.priorityColor,
                  width: 3,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Time label
                Text(
                  _formatTimeOfDay(task.dueTime!),
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: task.priorityColor,
                  ),
                ),
                // Task title
                Expanded(
                  child: Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: CalendarColors.textPrimary(context),
                      height: 1.2,
                    ),
                    maxLines: clampedHeight > 40 ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatHour(int hour) {
    if (hour == 0) return '12 AM';
    if (hour < 12) return '$hour AM';
    if (hour == 12) return '12 PM';
    return '${hour - 12} PM';
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    if (time.minute == 0) {
      return '$hour $period';
    }
    return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
  }
}

/// Enhanced Day View with detailed hourly slots and unscheduled tasks section
class _DayView extends ConsumerStatefulWidget {
  final DateTime selectedDate;
  final void Function(Task) onTaskTap;
  final void Function(DateTime, DateTime) onDaySelected;
  final void Function(DateTime, TimeOfDay)? onAddTaskAtTime;

  const _DayView({
    super.key,
    required this.selectedDate,
    required this.onTaskTap,
    required this.onDaySelected,
    this.onAddTaskAtTime,
  });

  @override
  ConsumerState<_DayView> createState() => _DayViewState();
}

class _DayViewState extends ConsumerState<_DayView> {
  final ScrollController _scrollController = ScrollController();
  Task? _draggingTask;
  
  @override
  void initState() {
    super.initState();
    // Auto-scroll to current time if viewing today
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToCurrentTime();
    });
  }
  
  @override
  void didUpdateWidget(covariant _DayView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!isSameDay(oldWidget.selectedDate, widget.selectedDate)) {
      _scrollToCurrentTime();
    }
  }
  
  void _scrollToCurrentTime() {
    final now = DateTime.now();
    if (isSameDay(widget.selectedDate, now)) {
      final hourOffset = now.hour - 6;
      if (hourOffset >= 0 && hourOffset < 18) {
        final targetPosition = hourOffset * CalendarSizing.hourRowHeight;
        // Small delay to ensure layout is complete
        Future.delayed(const Duration(milliseconds: 100), () {
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              targetPosition - 50, // Scroll a bit above current time
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
            );
          }
        });
      }
    }
  }
  
  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  // Drag-and-drop helper methods
  bool _canDrop(Task? task, DateTime date, TimeOfDay time) {
    if (task == null) return false;
    if (task.status == TaskStatus.completed) return false;
    return true;
  }

  Future<void> _handleDrop(Task task, DateTime newDate, TimeOfDay newTime) async {
    // Create updated task
    final updatedTask = task.copyWith(
      dueDate: newDate,
      dueTime: newTime,
    );
    
    // Update database
    await ref.read(taskListProvider).updateTask(updatedTask);
    
    // Haptic feedback
    HapticFeedback.mediumImpact();
    
    // Show success message
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Task rescheduled to ${_formatDate(newDate)} at ${_formatTimeOfDay(newTime)}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    if (isSameDay(date, DateTime.now())) return 'Today';
    if (isSameDay(date, DateTime.now().add(const Duration(days: 1)))) return 'Tomorrow';
    return DateFormat('MMM d').format(date);
  }

  String _formatTimeOfDay(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    if (time.minute == 0) {
      return '$hour $period';
    }
    return '$hour:${time.minute.toString().padLeft(2, '0')} $period';
  }

  @override
  Widget build(BuildContext context) {
    // Optimized: Use map
    final tasksMap = ref.watch(calendarTasksMapProvider);
    
    // Filter tasks for selected date
    final normalizedSelectedDate = DateTime(widget.selectedDate.year, widget.selectedDate.month, widget.selectedDate.day);
    final dayTasks = tasksMap[normalizedSelectedDate] ?? [];
    
    // Separate timed vs unscheduled tasks
    final timedTasks = dayTasks.where((t) => t.dueTime != null).toList()
      ..sort((a, b) => (a.dueTime!.hour * 60 + a.dueTime!.minute)
          .compareTo(b.dueTime!.hour * 60 + b.dueTime!.minute));
    final unscheduledTasks = dayTasks.where((t) => t.dueTime == null).toList();
    
    return GestureDetector(
      onHorizontalDragEnd: (details) {
        if (details.primaryVelocity! > 0) {
          // Swipe Right -> Previous Day
          widget.onDaySelected(
            widget.selectedDate.subtract(const Duration(days: 1)),
            widget.selectedDate.subtract(const Duration(days: 1)),
          );
        } else if (details.primaryVelocity! < 0) {
          // Swipe Left -> Next Day
          widget.onDaySelected(
            widget.selectedDate.add(const Duration(days: 1)),
            widget.selectedDate.add(const Duration(days: 1)),
          );
        }
      },
      child: Stack(
        children: [
          Column(

        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Full date header
          _buildDateHeader(context),
          
          // Timeline and unscheduled section
          Expanded(
            child: SingleChildScrollView(
              controller: _scrollController,
              child: Column(
                children: [
                  // Hourly timeline
                  _buildDayTimeline(context, timedTasks),
                  
                  // Unscheduled tasks section at bottom
                  if (unscheduledTasks.isNotEmpty)
                    _buildUnscheduledSection(context, unscheduledTasks),
                    
                  // Bottom padding for FAB
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
          ),
          
          if (unscheduledTasks.isEmpty && timedTasks.isEmpty)
             const _EmptyStateOverlay(message: 'No tasks scheduled for this day'),
        ],
      ),
    );
  }

  Widget _buildDateHeader(BuildContext context) {
    final isToday = isSameDay(widget.selectedDate, DateTime.now());
    final isTomorrow = isSameDay(widget.selectedDate, DateTime.now().add(const Duration(days: 1)));
    final isYesterday = isSameDay(widget.selectedDate, DateTime.now().subtract(const Duration(days: 1)));
    
    String dateLabel;
    if (isToday) {
      dateLabel = 'Today';
    } else if (isTomorrow) {
      dateLabel = 'Tomorrow';
    } else if (isYesterday) {
      dateLabel = 'Yesterday';
    } else {
      dateLabel = DateFormat('EEEE').format(widget.selectedDate); // e.g., "Monday"
    }
    
    final fullDate = DateFormat('MMMM d, yyyy').format(widget.selectedDate);
    
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: CalendarColors.surface(context),
        border: Border(
          bottom: BorderSide(
            color: CalendarColors.timelineGrid(context),
          ),
        ),
      ),
      child: Row(
        children: [
          // Previous Day Arrow
          IconButton(
            onPressed: () => widget.onDaySelected(
              widget.selectedDate.subtract(const Duration(days: 1)),
              widget.selectedDate.subtract(const Duration(days: 1)),
            ),
            icon: Icon(Icons.chevron_left_rounded, color: CalendarColors.textSecondary(context)),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            iconSize: 28,
          ),
          
          const SizedBox(width: 12),

          // Date box
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isToday ? CalendarColors.primary : CalendarColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('E').format(widget.selectedDate).toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                    color: isToday ? Colors.white.withValues(alpha: 0.8) : CalendarColors.primary,
                  ),
                ),
                Text(
                  '${widget.selectedDate.day}',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: isToday ? Colors.white : CalendarColors.primary,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          
          // Date Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      dateLabel,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: CalendarColors.textPrimary(context),
                      ),
                    ),
                    if (isToday) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: CalendarColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'LIVE',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  fullDate,
                  style: TextStyle(
                    fontSize: 14,
                    color: CalendarColors.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),

          // Next Day Arrow
          IconButton(
            onPressed: () => widget.onDaySelected(
              widget.selectedDate.add(const Duration(days: 1)),
              widget.selectedDate.add(const Duration(days: 1)),
            ),
            icon: Icon(Icons.chevron_right_rounded, color: CalendarColors.textSecondary(context)),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            iconSize: 28,
          ),
        ],
      ),
    );
  }

  Widget _buildDayTimeline(BuildContext context, List<Task> timedTasks) {
    final hours = List.generate(18, (i) => i + 6); // 6 AM to 11 PM
    final now = DateTime.now();
    final isToday = isSameDay(widget.selectedDate, now);
    
    return Stack(
      children: [
        // Hour rows with half-hour lines
        Column(
          children: hours.map((hour) {
            final isPast = isToday && now.hour > hour;
            
            return Column(
              children: [
                // Full hour row
                Container(
                  height: CalendarSizing.hourRowHeight / 2,
                  decoration: BoxDecoration(
                    color: isPast 
                      ? CalendarColors.surface(context).withValues(alpha: 0.3)
                      : null,
                    border: Border(
                      bottom: BorderSide(
                        color: CalendarColors.timelineGrid(context).withValues(alpha: 0.3),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Time label
                      SizedBox(
                        width: CalendarSizing.timeColumnWidth,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Text(
                            _formatHour(hour),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: isPast 
                                ? CalendarColors.textMuted(context)
                                : CalendarColors.textSecondary(context),
                            ),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ),
                      
                      // Empty slot area - Full hour
                      Expanded(
                        child: DragTarget<Task>(
                          onWillAcceptWithDetails: (details) => _canDrop(details.data, widget.selectedDate, TimeOfDay(hour: hour, minute: 0)),
                          onAcceptWithDetails: (details) async {
                            await _handleDrop(details.data, widget.selectedDate, TimeOfDay(hour: hour, minute: 0));
                          },
                          builder: (context, candidateData, rejectedData) {
                            final isHovering = candidateData.isNotEmpty;
                            return InkWell(
                              onTap: () {
                                 widget.onAddTaskAtTime?.call(
                                   widget.selectedDate,
                                   TimeOfDay(hour: hour, minute: 0),
                                 );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: CalendarColors.timelineGrid(context),
                                    ),
                                  ),
                                  color: isHovering 
                                    ? CalendarColors.primary.withValues(alpha: 0.1)
                                    : null,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                // Half-hour row
                Container(
                  height: CalendarSizing.hourRowHeight / 2,
                  decoration: BoxDecoration(
                    color: isPast 
                      ? CalendarColors.surface(context).withValues(alpha: 0.3)
                      : null,
                    border: Border(
                      bottom: BorderSide(
                        color: CalendarColors.timelineGrid(context),
                        width: 0.5,
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      SizedBox(width: CalendarSizing.timeColumnWidth),
                      // Half-hour slot
                      Expanded(
                        child: DragTarget<Task>(
                          onWillAcceptWithDetails: (details) => _canDrop(details.data, widget.selectedDate, TimeOfDay(hour: hour, minute: 30)),
                          onAcceptWithDetails: (details) async {
                            await _handleDrop(details.data, widget.selectedDate, TimeOfDay(hour: hour, minute: 30));
                          },
                          builder: (context, candidateData, rejectedData) {
                            final isHovering = candidateData.isNotEmpty;
                            return InkWell(
                              onTap: () {
                                 widget.onAddTaskAtTime?.call(
                                   widget.selectedDate,
                                   TimeOfDay(hour: hour, minute: 30),
                                 );
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    left: BorderSide(
                                      color: CalendarColors.timelineGrid(context),
                                    ),
                                  ),
                                  color: isHovering 
                                    ? CalendarColors.primary.withValues(alpha: 0.1)
                                    : null,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
        
        // Current time indicator (for today)
        if (isToday && now.hour >= 6 && now.hour < 24)
          _buildCurrentTimeIndicator(context, now),
        
        // Task blocks positioned on timeline
        ..._buildTaskBlocks(context, timedTasks),
      ],
    );
  }

  List<Widget> _buildTaskBlocks(BuildContext context, List<Task> timedTasks) {
    final blocks = <Widget>[];
    
    for (final task in timedTasks) {
      if (task.dueTime == null) continue;
      
      final hour = task.dueTime!.hour;
      final minute = task.dueTime!.minute;
      
      final hourOffset = hour - 6;
      if (hourOffset < 0 || hourOffset >= 18) continue;
      
      final top = (hourOffset + minute / 60) * CalendarSizing.hourRowHeight;
      
      // Calculate block height based on duration (default 1 hour)
      final durationMinutes = task.estimatedDuration?.inMinutes ?? 60;
      final blockHeight = (durationMinutes / 60) * CalendarSizing.hourRowHeight;
      final clampedHeight = blockHeight.clamp(48.0, CalendarSizing.hourRowHeight * 3);
      
      blocks.add(
        Positioned(
          top: top,
          left: CalendarSizing.timeColumnWidth + 8,
          right: 16,
          child: LongPressDraggable<Task>(
            data: task,
            delay: const Duration(milliseconds: 500),
            hapticFeedbackOnStart: true,
            onDragStarted: () {
              setState(() {
                _draggingTask = task;
              });
              HapticFeedback.mediumImpact();
            },
            onDragEnd: (details) {
              setState(() {
                _draggingTask = null;
              });
            },
            feedback: Material(
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              child: Opacity(
                opacity: 0.9,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width - CalendarSizing.timeColumnWidth - 24,
                  child: _buildDetailedTaskBlock(context, task, clampedHeight),
                ),
              ),
            ),
            childWhenDragging: Opacity(
              opacity: 0.3,
              child: _buildDetailedTaskBlock(context, task, clampedHeight),
            ),
            child: GestureDetector(
              onTap: () => widget.onTaskTap(task),
              child: _buildDetailedTaskBlock(context, task, clampedHeight),
            ),
          ),
        ),
      );
    }
    
    return blocks;
  }

  Widget _buildDetailedTaskBlock(BuildContext context, Task task, double height) {
    final hasDescription = task.description != null && task.description!.isNotEmpty;
    
    return Container(
      height: height,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: task.priorityColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(
            color: task.priorityColor,
            width: 4,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Time and priority row
          Row(
            children: [
              // Time badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: task.priorityColor.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  _formatTime(task.dueTime!),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: task.priorityColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              
              // Duration if set
              if (task.estimatedDuration != null)
                Text(
                  '${task.estimatedDuration!.inMinutes} min',
                  style: TextStyle(
                    fontSize: 10,
                    color: CalendarColors.textMuted(context),
                  ),
                ),
              
              const Spacer(),
              
              // Completion checkbox
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: task.isCompleted 
                      ? Colors.green.shade400 
                      : CalendarColors.textMuted(context),
                    width: 2,
                  ),
                  color: task.isCompleted ? Colors.green.shade400 : null,
                ),
                child: task.isCompleted 
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
              ),
            ],
          ),
          
          const SizedBox(height: 4),
          
          // Task title
          Text(
            task.title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: task.isCompleted 
                ? CalendarColors.textMuted(context)
                : CalendarColors.textPrimary(context),
              decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            ),
            maxLines: height > 60 ? 2 : 1,
            overflow: TextOverflow.ellipsis,
          ),
          
          // Description preview (if space allows)
          if (hasDescription && height > 80) ...[
            const SizedBox(height: 2),
            Text(
              task.description!,
              style: TextStyle(
                fontSize: 12,
                color: CalendarColors.textSecondary(context),
                height: 1.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          
          // Bottom row: project and subtasks
          if (height > 60) ...[
            const Spacer(),
            Row(
              children: [
                // Project label
                if (task.projectId != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: CalendarColors.surface(context),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: CalendarColors.textMuted(context).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Text(
                      task.projectId!,
                      style: TextStyle(
                        fontSize: 10,
                        color: CalendarColors.textSecondary(context),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                
                // Tags indicator
                if (task.tags.isNotEmpty)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.label_outline,
                        size: 12,
                        color: CalendarColors.textMuted(context),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${task.tags.length}',
                        style: TextStyle(
                          fontSize: 10,
                          color: CalendarColors.textMuted(context),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnscheduledSection(BuildContext context, List<Task> tasks) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CalendarColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CalendarColors.textMuted(context).withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                Icons.schedule_outlined,
                size: 18,
                color: CalendarColors.textSecondary(context),
              ),
              const SizedBox(width: 8),
              Text(
                'No Time Set',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: CalendarColors.textSecondary(context),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: CalendarColors.primary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${tasks.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: CalendarColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          
          // Task list
          ...tasks.map((task) => _buildUnscheduledTask(context, task)),
        ],
      ),
    );
  }

  Widget _buildUnscheduledTask(BuildContext context, Task task) {
    return GestureDetector(
      onTap: () => widget.onTaskTap(task),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark 
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border(
            left: BorderSide(
              color: task.priorityColor,
              width: 3,
            ),
          ),
        ),
        child: Row(
          children: [
            // Checkbox
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: task.isCompleted 
                    ? Colors.green.shade400 
                    : CalendarColors.textMuted(context),
                  width: 2,
                ),
                color: task.isCompleted ? Colors.green.shade400 : null,
              ),
              child: task.isCompleted 
                ? const Icon(Icons.check, size: 14, color: Colors.white)
                : null,
            ),
            const SizedBox(width: 12),
            
            // Task info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    task.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: task.isCompleted 
                        ? CalendarColors.textMuted(context)
                        : CalendarColors.textPrimary(context),
                      decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (task.projectId != null)
                    Text(
                      task.projectId!,
                      style: TextStyle(
                        fontSize: 12,
                        color: CalendarColors.textSecondary(context),
                      ),
                    ),
                ],
              ),
            ),
            
            // Priority dot
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: task.priorityColor,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentTimeIndicator(BuildContext context, DateTime now) {
    final hourOffset = now.hour - 6;
    final minuteFraction = now.minute / 60;
    final top = (hourOffset + minuteFraction) * CalendarSizing.hourRowHeight;
    
    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Row(
        children: [
          // Time label
          SizedBox(
            width: CalendarSizing.timeColumnWidth - 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: CalendarColors.currentTimeLine,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                DateFormat('h:mm').format(now),
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          // Red dot
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: CalendarColors.currentTimeLine,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: CalendarColors.currentTimeLine.withValues(alpha: 0.3),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
          // Red line
          Expanded(
            child: Container(
              height: 2,
              decoration: BoxDecoration(
                color: CalendarColors.currentTimeLine,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatHour(int hour) {
    if (hour == 0) return '12 AM';
    if (hour < 12) return '$hour AM';
    if (hour == 12) return '12 PM';
    return '${hour - 12} PM';
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }
}

class _CalendarEmptyState extends StatelessWidget {
  final String message;
  final IconData icon;

  const _CalendarEmptyState({
    required this.message,
    this.icon = Icons.event_available,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 48,
            color: CalendarColors.textMuted(context).withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            message,
            style: TextStyle(
              fontSize: 16,
              color: CalendarColors.textSecondary(context),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap + to add a task',
            style: TextStyle(
              fontSize: 14,
              color: CalendarColors.textMuted(context),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateOverlay extends StatelessWidget {
  final String message;
  
  const _EmptyStateOverlay({required this.message});

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.event_note,
                size: 64,
                color: Theme.of(context).dividerColor.withValues(alpha: 0.1),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).disabledColor.withValues(alpha: 0.5),
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
