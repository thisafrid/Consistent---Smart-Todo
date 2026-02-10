/// Recurring Tasks Screen
/// 
/// Displays all tasks with recurring patterns, allowing users to:
/// - View all recurring tasks in one place
/// - See upcoming occurrences
/// - Quickly access task details
/// - Skip or complete recurring tasks
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/task.dart';
import '../../models/recurring_pattern.dart';
import '../../providers/task_list_provider.dart';
import '../../widgets/recurrence_icon.dart';
import '../../widgets/empty_state_widget.dart';
import '../task_details/task_details_screen.dart';
import 'task_item.dart';

/// Screen showing all recurring tasks
class RecurringTasksScreen extends ConsumerWidget {
  const RecurringTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    
    // Get all recurring tasks
    final allTasks = ref.watch(taskListProvider).state.tasks;
    final recurringTasks = allTasks
        .where((t) => t.isRecurring && !t.isCompleted)
        .toList()
      ..sort((a, b) => (a.dueDate ?? DateTime.now())
          .compareTo(b.dueDate ?? DateTime.now()));
    
    // Group by recurrence type
    final dailyTasks = recurringTasks
        .where((t) => t.recurringPattern?.type == RecurrenceType.daily)
        .toList();
    final weeklyTasks = recurringTasks
        .where((t) => t.recurringPattern?.type == RecurrenceType.weekly)
        .toList();
    final monthlyTasks = recurringTasks
        .where((t) => t.recurringPattern?.type == RecurrenceType.monthly)
        .toList();
    final yearlyTasks = recurringTasks
        .where((t) => t.recurringPattern?.type == RecurrenceType.yearly)
        .toList();

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        elevation: 0,
        title: Row(
          children: [
            Icon(
              Icons.repeat,
              color: theme.primaryColor,
              size: 24,
            ),
            const SizedBox(width: 12),
            const Text('Recurring Tasks'),
          ],
        ),
      ),
      body: recurringTasks.isEmpty
          ? _buildEmptyState(context, isDark)
          : ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                // Stats Card
                _buildStatsCard(context, recurringTasks, isDark),
                
                const SizedBox(height: 24),
                
                // Daily recurring
                if (dailyTasks.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    'Daily',
                    Icons.today,
                    dailyTasks.length,
                    isDark,
                  ),
                  ...dailyTasks.map((task) => _buildTaskTile(context, ref, task)),
                  const SizedBox(height: 16),
                ],
                
                // Weekly recurring
                if (weeklyTasks.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    'Weekly',
                    Icons.view_week,
                    weeklyTasks.length,
                    isDark,
                  ),
                  ...weeklyTasks.map((task) => _buildTaskTile(context, ref, task)),
                  const SizedBox(height: 16),
                ],
                
                // Monthly recurring
                if (monthlyTasks.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    'Monthly',
                    Icons.calendar_month,
                    monthlyTasks.length,
                    isDark,
                  ),
                  ...monthlyTasks.map((task) => _buildTaskTile(context, ref, task)),
                  const SizedBox(height: 16),
                ],
                
                // Yearly recurring
                if (yearlyTasks.isNotEmpty) ...[
                  _buildSectionHeader(
                    context,
                    'Yearly',
                    Icons.event,
                    yearlyTasks.length,
                    isDark,
                  ),
                  ...yearlyTasks.map((task) => _buildTaskTile(context, ref, task)),
                  const SizedBox(height: 16),
                ],
                
                const SizedBox(height: 60),
              ],
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.repeat_rounded,
            size: 80,
            color: isDark ? Colors.grey[700] : Colors.grey[300],
          ),
          const SizedBox(height: 24),
          Text(
            'No recurring tasks',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Create a task and set it to repeat\nto see it here',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              color: isDark ? Colors.grey[500] : Colors.grey[500],
            ),
          ),
          const SizedBox(height: 32),
          OutlinedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.add),
            label: const Text('Create Task'),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard(
    BuildContext context,
    List<Task> recurringTasks,
    bool isDark,
  ) {
    final theme = Theme.of(context);
    
    // Calculate totals
    final totalActive = recurringTasks.length;
    final dueTodayCount = recurringTasks
        .where((t) => t.dueDate != null && _isToday(t.dueDate!))
        .length;
    final overdueCount = recurringTasks
        .where((t) => t.isOverdue)
        .length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              theme.primaryColor.withOpacity(0.15),
              theme.primaryColor.withOpacity(0.05),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.primaryColor.withOpacity(0.2),
          ),
        ),
        child: Row(
          children: [
            _buildStatItem(
              context,
              totalActive.toString(),
              'Active',
              Icons.repeat,
              theme.primaryColor,
            ),
            _buildDivider(isDark),
            _buildStatItem(
              context,
              dueTodayCount.toString(),
              'Due Today',
              Icons.today,
              Colors.blue,
            ),
            _buildDivider(isDark),
            _buildStatItem(
              context,
              overdueCount.toString(),
              'Overdue',
              Icons.warning_amber_rounded,
              Colors.orange,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(
    BuildContext context,
    String value,
    String label,
    IconData icon,
    Color color,
  ) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).brightness == Brightness.dark
                  ? Colors.grey[400]
                  : Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Container(
      height: 50,
      width: 1,
      color: isDark ? Colors.grey[700] : Colors.grey[300],
    );
  }

  Widget _buildSectionHeader(
    BuildContext context,
    String title,
    IconData icon,
    int count,
    bool isDark,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          Icon(
            icon,
            size: 20,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
          const SizedBox(width: 8),
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
              color: isDark ? Colors.grey[400] : Colors.grey[600],
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isDark ? Colors.grey[800] : Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTaskTile(BuildContext context, WidgetRef ref, Task task) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Material(
        color: isDark ? Colors.grey[900] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        elevation: isDark ? 0 : 1,
        child: InkWell(
          onTap: () => openTaskDetails(context, task),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // Checkbox
                GestureDetector(
                  onTap: () => ref.read(taskListProvider).toggleComplete(task.id),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark ? Colors.grey[600]! : Colors.grey[400]!,
                        width: 2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                
                // Task info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          if (task.recurringPattern != null) ...[
                            RecurrenceIcon(
                              pattern: task.recurringPattern!,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              task.recurringPattern!.toHumanReadable(),
                              style: TextStyle(
                                fontSize: 13,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                          ],
                          if (task.dueDate != null) ...[
                            const SizedBox(width: 12),
                            Icon(
                              Icons.calendar_today,
                              size: 12,
                              color: task.isOverdue 
                                  ? Colors.red 
                                  : (isDark ? Colors.grey[500] : Colors.grey[500]),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              _formatDueDate(task.dueDate!),
                              style: TextStyle(
                                fontSize: 12,
                                color: task.isOverdue 
                                    ? Colors.red 
                                    : (isDark ? Colors.grey[500] : Colors.grey[500]),
                                fontWeight: task.isOverdue ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                
                // Skip button
                IconButton(
                  onPressed: () => ref.read(taskListProvider).skipToNextOccurrence(task.id),
                  icon: Icon(
                    Icons.skip_next_rounded,
                    color: isDark ? Colors.grey[500] : Colors.grey[400],
                  ),
                  tooltip: 'Skip to next',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  bool _isToday(DateTime date) {
    final now = DateTime.now();
    return date.year == now.year && 
           date.month == now.month && 
           date.day == now.day;
  }

  String _formatDueDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = target.difference(today).inDays;

    if (diff < 0) {
      return diff == -1 ? 'Yesterday' : '${-diff}d overdue';
    } else if (diff == 0) {
      return 'Today';
    } else if (diff == 1) {
      return 'Tomorrow';
    } else if (diff < 7) {
      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      return days[date.weekday - 1];
    } else {
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                     'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}';
    }
  }
}
