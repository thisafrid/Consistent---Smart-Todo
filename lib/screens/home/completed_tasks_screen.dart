import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/task_list_provider.dart';
import '../../models/task.dart';
import 'task_item.dart';
import '../../widgets/empty_state_widget.dart';

class CompletedTasksScreen extends ConsumerWidget {
  const CompletedTasksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Get all completed tasks, sorted by completedAt descending
    final tasks = ref.watch(taskListProvider.select((notifier) => 
      notifier.state.tasks.where((t) => t.isCompleted).toList()
        ..sort((a, b) => (b.completedAt ?? DateTime(1970)).compareTo(a.completedAt ?? DateTime(1970)))
    ));
    
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Group tasks by date
    final groupedTasks = <String, List<Task>>{};
    for (final task in tasks) {
      if (task.completedAt == null) continue;
      final dateLabel = _getDateLabel(task.completedAt!);
      groupedTasks.putIfAbsent(dateLabel, () => []).add(task);
    }

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121212) : Colors.grey.shade50,
      appBar: AppBar(
        title: const Text('Logbook'),
        backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        elevation: 0,
        actions: [
          if (tasks.isNotEmpty)
            TextButton.icon(
              onPressed: () => _confirmClearAll(context, ref),
              icon: const Icon(Icons.delete_sweep_outlined, size: 20, color: Colors.red),
              label: const Text('Clear All', style: TextStyle(color: Colors.red)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: tasks.isEmpty
          ? const Center(child: EmptyStateWidget.noCompleted())
          : ListView.builder(
              padding: const EdgeInsets.only(bottom: 30),
              cacheExtent: 500, // Pre-render items outside viewport for smoother scrolling
              itemCount: groupedTasks.length,
              itemBuilder: (context, index) {
                final label = groupedTasks.keys.elementAt(index);
                final groupTasks = groupedTasks[label]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader(context, label, groupTasks.length),
                    ...groupTasks.map((task) => _buildLogbookItem(context, ref, task)),
                  ],
                );
              },
            ),
    );
  }

  String _getDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly.isAtSameMomentAs(today)) {
      return 'Today';
    } else if (dateOnly.isAtSameMomentAs(yesterday)) {
      return 'Yesterday';
    } else {
      // Format: MMM d, yyyy (e.g., Dec 25, 2024)
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${months[date.month - 1]} ${date.day}, ${date.year}';
    }
  }

  Widget _buildSectionHeader(BuildContext context, String title, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            count.toString(),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Theme.of(context).colorScheme.onSurface.withOpacity(0.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogbookItem(BuildContext context, WidgetRef ref, Task task) {
    final completedTime = task.completedAt != null
        ? '${task.completedAt!.hour > 12 ? (task.completedAt!.hour - 12) : (task.completedAt!.hour == 0 ? 12 : task.completedAt!.hour)}:${task.completedAt!.minute.toString().padLeft(2, '0')} ${task.completedAt!.hour >= 12 ? 'PM' : 'AM'}'
        : '';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: TaskItem(
        task: task,
        onTap: () {}, // Make read-only or open details
        onToggle: () {
           // Optionally allow un-completing from logbook
           ref.read(taskListProvider).toggleComplete(task.id);
        },
        onDelete: () {
           ref.read(taskListProvider).removeTask(task.id);
        },
        completedTime: completedTime,
        isFlat: true,
        // We will repurpose user of TaskItem slightly or trust it handles completed state well.
        // TaskItem usually crosses out title. 
        // We can add a subtitle for time? TaskItem might not support subtitle override.
        // Let's check TaskItem. Assuming standard usage first.
      ),
    );
  }
 
  Future<void> _confirmClearAll(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear logbook?'),
        content: const Text('This will permanently delete your completion history.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      ref.read(taskListProvider).clearCompleted();
    }
  }
}
