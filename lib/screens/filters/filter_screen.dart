/// Filter Screen
///
/// Full-screen experience for filtering tasks with modern, minimal UI.
/// Replaces the bottom sheet for a more spacious, user-friendly experience.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/task_filter.dart';
import '../../models/task.dart';
import '../../providers/filter_provider.dart';
import 'filter_theme.dart';

/// Full-screen Filter experience
class FilterScreen extends ConsumerStatefulWidget {
  const FilterScreen({super.key});

  @override
  ConsumerState<FilterScreen> createState() => _FilterScreenState();
}

class _FilterScreenState extends ConsumerState<FilterScreen> {
  // Local state for pending changes (apply on button press)
  late TimeFilter _selectedTimeFilter;
  late TaskStatus? _selectedStatus;
  late bool _highPriorityOnly;
  late SortOption _selectedSort;

  @override
  void initState() {
    super.initState();
    _initFromCurrentFilter();
  }

  void _initFromCurrentFilter() {
    final filter = ref.read(taskFilterProvider);
    _selectedTimeFilter = filter.timeFilter;
    _selectedStatus = filter.status;
    _highPriorityOnly = filter.priorities.contains(TaskPriority.high) ||
        filter.priorities.contains(TaskPriority.urgent);
    _selectedSort = filter.sortOption;
  }

  void _resetAll() {
    setState(() {
      _selectedTimeFilter = TimeFilter.all;
      _selectedStatus = null;
      _highPriorityOnly = false;
      _selectedSort = SortOption.dueDateAsc;
    });
  }

  void _applyFilters() {
    final notifier = ref.read(taskFilterProvider.notifier);

    // Build priority list
    List<TaskPriority> priorities = [];
    if (_highPriorityOnly) {
      priorities = [TaskPriority.high, TaskPriority.urgent];
    }

    notifier.setFilter(TaskFilter(
      timeFilter: _selectedTimeFilter,
      status: _selectedStatus,
      priorities: priorities,
      sortOption: _selectedSort,
    ));

    Navigator.pop(context);
  }

  bool get _hasChanges {
    final current = ref.read(taskFilterProvider);
    return _selectedTimeFilter != current.timeFilter ||
        _selectedStatus != current.status ||
        _selectedSort != current.sortOption ||
        _highPriorityOnly !=
            (current.priorities.contains(TaskPriority.high) ||
                current.priorities.contains(TaskPriority.urgent));
  }

  int get _activeFilterCount {
    int count = 0;
    if (_selectedTimeFilter != TimeFilter.all) count++;
    if (_selectedStatus != null) count++;
    if (_highPriorityOnly) count++;
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: FilterColors.background(context),
      appBar: AppBar(
        backgroundColor: FilterColors.background(context),
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
          tooltip: 'Close',
        ),
        title: Text(
          'Filters',
          style: FilterTypography.title.copyWith(
            color: FilterColors.textPrimary(context),
          ),
        ),
        centerTitle: false,
        actions: [
          TextButton(
            onPressed: _resetAll,
            child: Text(
              'Reset All',
              style: FilterTypography.resetButton.copyWith(
                color: FilterColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Active filters indicator
          if (_activeFilterCount > 0)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: FilterColors.selectedBackground(context),
                border: Border(
                  bottom: BorderSide(
                    color: FilterColors.border(context),
                    width: 0.5,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_list,
                    size: 18,
                    color: FilterColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$_activeFilterCount filter${_activeFilterCount > 1 ? 's' : ''} active',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: FilterColors.primary,
                    ),
                  ),
                ],
              ),
            ),

          // Filter sections
          Expanded(
            child: SingleChildScrollView(
              padding: FilterSpacing.screenPadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Quick Filters Section
                  _buildSectionHeader('QUICK FILTERS'),
                  _buildFilterOption(
                    icon: Icons.all_inclusive_rounded,
                    label: 'All Tasks',
                    isSelected: _selectedTimeFilter == TimeFilter.all,
                    onTap: () =>
                        setState(() => _selectedTimeFilter = TimeFilter.all),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.today_rounded,
                    label: 'Today',
                    subtitle: 'Tasks due today',
                    isSelected: _selectedTimeFilter == TimeFilter.today,
                    onTap: () =>
                        setState(() => _selectedTimeFilter = TimeFilter.today),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.date_range_rounded,
                    label: 'Upcoming',
                    subtitle: 'Next 7 days',
                    isSelected: _selectedTimeFilter == TimeFilter.thisWeek,
                    onTap: () => setState(
                        () => _selectedTimeFilter = TimeFilter.thisWeek),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.event_busy_rounded,
                    label: 'No Due Date',
                    isSelected: _selectedTimeFilter == TimeFilter.noDate,
                    onTap: () =>
                        setState(() => _selectedTimeFilter = TimeFilter.noDate),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.warning_amber_rounded,
                    label: 'Overdue',
                    iconColor: FilterColors.error,
                    isSelected: _selectedTimeFilter == TimeFilter.overdue,
                    onTap: () => setState(
                        () => _selectedTimeFilter = TimeFilter.overdue),
                  ),

                  // Status Section
                  _buildSectionHeader('STATUS'),
                  _buildFilterOption(
                    icon: Icons.list_alt_rounded,
                    label: 'All Tasks',
                    isSelected: _selectedStatus == null,
                    onTap: () => setState(() => _selectedStatus = null),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.radio_button_unchecked_rounded,
                    label: 'Active Only',
                    subtitle: 'Hide completed tasks',
                    isSelected: _selectedStatus == TaskStatus.pending,
                    onTap: () =>
                        setState(() => _selectedStatus = TaskStatus.pending),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.check_circle_outline_rounded,
                    label: 'Completed Only',
                    isSelected: _selectedStatus == TaskStatus.completed,
                    onTap: () =>
                        setState(() => _selectedStatus = TaskStatus.completed),
                  ),

                  // Priority Section
                  _buildSectionHeader('PRIORITY'),
                  _buildFilterOption(
                    icon: Icons.flag_outlined,
                    label: 'All Priorities',
                    isSelected: !_highPriorityOnly,
                    onTap: () => setState(() => _highPriorityOnly = false),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.flag_rounded,
                    label: 'High Priority Only',
                    subtitle: 'High & Urgent tasks',
                    iconColor: FilterColors.priorityHigh,
                    isSelected: _highPriorityOnly,
                    onTap: () => setState(() => _highPriorityOnly = true),
                  ),

                  // Sort Section
                  _buildSectionHeader('SORT BY'),
                  _buildFilterOption(
                    icon: Icons.calendar_today_rounded,
                    label: 'Due Date',
                    isSelected: _selectedSort == SortOption.dueDateAsc ||
                        _selectedSort == SortOption.dueDateDesc,
                    onTap: () =>
                        setState(() => _selectedSort = SortOption.dueDateAsc),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.priority_high_rounded,
                    label: 'Priority',
                    subtitle: 'High to low',
                    isSelected: _selectedSort == SortOption.priorityDesc ||
                        _selectedSort == SortOption.priorityAsc,
                    onTap: () =>
                        setState(() => _selectedSort = SortOption.priorityDesc),
                  ),
                  const SizedBox(height: 8),
                  _buildFilterOption(
                    icon: Icons.schedule_rounded,
                    label: 'Created Date',
                    subtitle: 'Newest first',
                    isSelected: _selectedSort == SortOption.createdDesc ||
                        _selectedSort == SortOption.createdAsc,
                    onTap: () =>
                        setState(() => _selectedSort = SortOption.createdDesc),
                  ),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),

          // Apply Button
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: FilterColors.background(context),
              border: Border(
                top: BorderSide(
                  color: FilterColors.border(context),
                  width: 0.5,
                ),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  onPressed: _applyFilters,
                  style: FilledButton.styleFrom(
                    backgroundColor: FilterColors.primary,
                    disabledBackgroundColor: isDark
                        ? Colors.white.withValues(alpha: 0.1)
                        : Colors.grey.shade200,
                    shape: RoundedRectangleBorder(
                      borderRadius: FilterRadius.buttonRadius,
                    ),
                  ),
                  child: Text(
                    _activeFilterCount > 0
                        ? 'Apply Filters ($_activeFilterCount)'
                        : 'Apply Filters',
                    style: FilterTypography.buttonPrimary.copyWith(
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: FilterSpacing.sectionPadding,
      child: Text(
        title,
        style: FilterTypography.sectionHeader.copyWith(
          color: FilterColors.textSecondary(context),
        ),
      ),
    );
  }

  Widget _buildFilterOption({
    required IconData icon,
    required String label,
    String? subtitle,
    Color? iconColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isSelected
          ? FilterColors.selectedBackground(context)
          : FilterColors.unselectedBackground(context),
      borderRadius: FilterRadius.optionRadius,
      child: InkWell(
        onTap: onTap,
        borderRadius: FilterRadius.optionRadius,
        child: Container(
          padding: FilterSpacing.optionPadding,
          child: Row(
            children: [
              Icon(
                icon,
                size: 24,
                color: isSelected
                    ? FilterColors.primary
                    : iconColor ?? FilterColors.textSecondary(context),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: (isSelected
                              ? FilterTypography.optionLabelSelected
                              : FilterTypography.optionLabel)
                          .copyWith(
                        color: isSelected
                            ? FilterColors.primary
                            : FilterColors.textPrimary(context),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: FilterColors.textSecondary(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_rounded,
                  size: 22,
                  color: FilterColors.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
