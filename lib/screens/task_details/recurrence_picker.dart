/// Recurrence Picker - Bottom sheet for selecting recurrence patterns
/// 
/// Features:
/// - Quick presets: Daily, Weekly, Monthly, Yearly
/// - Custom pattern builder with interval selector
/// - Weekday toggles for weekly patterns
/// - End condition selector (never, after X times, until date)
/// - Preview of next 5 occurrence dates
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../models/recurring_pattern.dart';
import '../../utils/smooth_bottom_sheet.dart';

/// Shows recurrence picker bottom sheet and returns selected pattern
Future<RecurringPattern?> showRecurrencePicker(
  BuildContext context, {
  RecurringPattern? initialPattern,
  DateTime? startDate,
}) async {
  return SmoothBottomSheet.show<RecurringPattern>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => RecurrencePickerSheet(
      initialPattern: initialPattern,
      startDate: startDate ?? DateTime.now(),
    ),
  );
}

/// Bottom sheet for selecting recurrence patterns
class RecurrencePickerSheet extends StatefulWidget {
  final RecurringPattern? initialPattern;
  final DateTime startDate;

  const RecurrencePickerSheet({
    super.key,
    this.initialPattern,
    required this.startDate,
  });

  @override
  State<RecurrencePickerSheet> createState() => _RecurrencePickerSheetState();
}

class _RecurrencePickerSheetState extends State<RecurrencePickerSheet> {
  late RecurrenceType _selectedType;
  late int _interval;
  late List<Weekday> _selectedWeekdays;
  late int _dayOfMonth;
  late RecurrenceEndCondition _endCondition;
  late int _maxOccurrences;
  DateTime? _endDate;
  bool _isRelative = false;

  @override
  void initState() {
    super.initState();
    _initFromPattern(widget.initialPattern);
  }

  void _initFromPattern(RecurringPattern? pattern) {
    if (pattern != null) {
      _selectedType = pattern.type;
      _interval = pattern.interval;
      _selectedWeekdays = List.from(pattern.weekdays);
      _dayOfMonth = pattern.dayOfMonth ?? widget.startDate.day;
      _endCondition = pattern.endCondition;
      _maxOccurrences = pattern.maxOccurrences ?? 10;
      _endDate = pattern.endDate;
      _isRelative = pattern.isRelative;
    } else {
      _selectedType = RecurrenceType.daily;
      _interval = 1;
      _selectedWeekdays = [];
      _dayOfMonth = widget.startDate.day;
      _endCondition = RecurrenceEndCondition.never;
      _maxOccurrences = 10;
      _endDate = null;
      _isRelative = false;
    }
  }

  RecurringPattern _buildPattern() {
    return RecurringPattern(
      type: _selectedType,
      interval: _interval,
      weekdays: _selectedWeekdays,
      dayOfMonth: _selectedType == RecurrenceType.monthly ? _dayOfMonth : null,
      endCondition: _endCondition,
      maxOccurrences: _endCondition == RecurrenceEndCondition.afterCount 
          ? _maxOccurrences 
          : null,
      endDate: _endCondition == RecurrenceEndCondition.untilDate ? _endDate : null,
      isRelative: _isRelative,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Column(
          children: [
            // Drag handle
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(top: 12, bottom: 4),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[700] : Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Repeat',
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Row(
                    children: [
                      if (widget.initialPattern != null)
                        TextButton(
                          onPressed: () => Navigator.pop(context, null),
                          child: Text(
                            'Clear',
                            style: TextStyle(color: Colors.red[400]),
                          ),
                        ),
                      TextButton(
                        onPressed: () => Navigator.pop(context, _buildPattern()),
                        child: Text(
                          'Save',
                          style: TextStyle(
                            color: primaryColor,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Content
            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  // Quick presets
                  _buildQuickPresets(isDark, primaryColor),
                  const SizedBox(height: 24),
                  
                  // Interval selector
                  _buildIntervalSelector(isDark),
                  const SizedBox(height: 24),
                  
                  // Weekday selector (for weekly)
                  if (_selectedType == RecurrenceType.weekly) ...[
                    _buildWeekdaySelector(isDark, primaryColor),
                    const SizedBox(height: 24),
                  ],
                  
                  // Day of month selector (for monthly)
                  if (_selectedType == RecurrenceType.monthly) ...[
                    _buildDayOfMonthSelector(isDark, primaryColor),
                    const SizedBox(height: 24),
                  ],

                  // Relative mode toggle
                  _buildRelativeModeToggle(isDark, primaryColor),
                  const SizedBox(height: 24),
                  
                  // End condition
                  _buildEndConditionSelector(isDark, primaryColor),
                  const SizedBox(height: 24),
                  
                  // Preview
                  _buildPreviewSection(isDark),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickPresets(bool isDark, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Frequency',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _buildPresetChip('Daily', RecurrenceType.daily, isDark, primaryColor),
            const SizedBox(width: 8),
            _buildPresetChip('Weekly', RecurrenceType.weekly, isDark, primaryColor),
            const SizedBox(width: 8),
            _buildPresetChip('Monthly', RecurrenceType.monthly, isDark, primaryColor),
            const SizedBox(width: 8),
            _buildPresetChip('Yearly', RecurrenceType.yearly, isDark, primaryColor),
          ],
        ),
      ],
    );
  }

  Widget _buildPresetChip(
    String label,
    RecurrenceType type,
    bool isDark,
    Color primaryColor,
  ) {
    final isSelected = _selectedType == type;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          setState(() {
            _selectedType = type;
            if (type == RecurrenceType.weekly && _selectedWeekdays.isEmpty) {
              // Default to current day of week
              _selectedWeekdays = [Weekday.values[widget.startDate.weekday - 1]];
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected 
                ? primaryColor.withOpacity(0.15)
                : isDark ? Colors.grey[800] : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? primaryColor : Colors.transparent,
              width: 2,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected 
                    ? primaryColor
                    : isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIntervalSelector(bool isDark) {
    String unitLabel;
    switch (_selectedType) {
      case RecurrenceType.daily:
        unitLabel = _interval == 1 ? 'day' : 'days';
        break;
      case RecurrenceType.weekly:
        unitLabel = _interval == 1 ? 'week' : 'weeks';
        break;
      case RecurrenceType.monthly:
        unitLabel = _interval == 1 ? 'month' : 'months';
        break;
      case RecurrenceType.yearly:
        unitLabel = _interval == 1 ? 'year' : 'years';
        break;
      case RecurrenceType.custom:
        unitLabel = _interval == 1 ? 'day' : 'days';
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Repeat every',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Interval stepper
            Container(
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[800] : Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove, size: 20),
                    onPressed: _interval > 1 
                        ? () => setState(() => _interval--) 
                        : null,
                    splashRadius: 20,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      '$_interval',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add, size: 20),
                    onPressed: _interval < 99 
                        ? () => setState(() => _interval++) 
                        : null,
                    splashRadius: 20,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              unitLabel,
              style: TextStyle(
                fontSize: 16,
                color: isDark ? Colors.grey[300] : Colors.grey[700],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildWeekdaySelector(bool isDark, Color primaryColor) {
    const weekdayLabels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'On these days',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(7, (index) {
            final weekday = Weekday.values[index];
            final isSelected = _selectedWeekdays.contains(weekday);
            
            return GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                setState(() {
                  if (isSelected) {
                    _selectedWeekdays.remove(weekday);
                  } else {
                    _selectedWeekdays.add(weekday);
                  }
                });
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isSelected 
                      ? primaryColor
                      : isDark ? Colors.grey[800] : Colors.grey[100],
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    weekdayLabels[index],
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: isSelected 
                          ? Colors.white
                          : isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildDayOfMonthSelector(bool isDark, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'On day',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[800] : Colors.grey[100],
            borderRadius: BorderRadius.circular(12),
          ),
          child: DropdownButton<int>(
            value: _dayOfMonth > 31 ? 1 : _dayOfMonth,
            isExpanded: true,
            underline: const SizedBox(),
            dropdownColor: isDark ? Colors.grey[800] : Colors.white,
            items: [
              ...List.generate(31, (i) => i + 1).map((day) => DropdownMenuItem(
                value: day,
                child: Text(_ordinal(day)),
              )),
              const DropdownMenuItem(
                value: -1,
                child: Text('Last day'),
              ),
            ],
            onChanged: (value) {
              if (value != null) {
                setState(() => _dayOfMonth = value);
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRelativeModeToggle(bool isDark, Color primaryColor) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'From completion date',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Next occurrence calculated from when you complete',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[500] : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        Switch(
          value: _isRelative,
          onChanged: (value) => setState(() => _isRelative = value),
          activeColor: primaryColor,
        ),
      ],
    );
  }

  Widget _buildEndConditionSelector(bool isDark, Color primaryColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ends',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        _buildEndOption(
          'Never',
          RecurrenceEndCondition.never,
          isDark,
          primaryColor,
        ),
        const SizedBox(height: 8),
        _buildEndOption(
          'After $_maxOccurrences times',
          RecurrenceEndCondition.afterCount,
          isDark,
          primaryColor,
          trailing: _endCondition == RecurrenceEndCondition.afterCount
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: _maxOccurrences > 1
                          ? () => setState(() => _maxOccurrences--)
                          : null,
                      splashRadius: 16,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32),
                    ),
                    Text(
                      '$_maxOccurrences',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: _maxOccurrences < 100
                          ? () => setState(() => _maxOccurrences++)
                          : null,
                      splashRadius: 16,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 32),
                    ),
                  ],
                )
              : null,
        ),
        const SizedBox(height: 8),
        _buildEndOption(
          _endDate != null 
              ? 'Until ${_formatDate(_endDate!)}'
              : 'Until specific date',
          RecurrenceEndCondition.untilDate,
          isDark,
          primaryColor,
          onTap: () async {
            final date = await showDatePicker(
              context: context,
              initialDate: _endDate ?? DateTime.now().add(const Duration(days: 30)),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
            );
            if (date != null) {
              setState(() {
                _endDate = date;
                _endCondition = RecurrenceEndCondition.untilDate;
              });
            }
          },
        ),
      ],
    );
  }

  Widget _buildEndOption(
    String label,
    RecurrenceEndCondition condition,
    bool isDark,
    Color primaryColor, {
    Widget? trailing,
    VoidCallback? onTap,
  }) {
    final isSelected = _endCondition == condition;
    
    return GestureDetector(
      onTap: () {
        if (onTap != null) {
          onTap();
        } else {
          HapticFeedback.lightImpact();
          setState(() => _endCondition = condition);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected 
              ? primaryColor.withOpacity(0.1)
              : isDark ? Colors.grey[800] : Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primaryColor : Colors.transparent,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              size: 20,
              color: isSelected ? primaryColor : Colors.grey,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewSection(bool isDark) {
    final pattern = _buildPattern();
    final previewDates = pattern.getPreviewDates(widget.startDate, count: 5);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Preview',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[850] : Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark ? Colors.grey[700]! : Colors.grey[200]!,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pattern.toHumanReadable(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Next occurrences:',
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[500] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: previewDates.map((date) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isDark ? Colors.grey[800] : Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _formatDate(date),
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? Colors.grey[300] : Colors.grey[700],
                    ),
                  ),
                )).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                   'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${weekdays[date.weekday - 1]}, ${months[date.month - 1]} ${date.day}';
  }

  String _ordinal(int n) {
    if (n >= 11 && n <= 13) return '${n}th';
    switch (n % 10) {
      case 1: return '${n}st';
      case 2: return '${n}nd';
      case 3: return '${n}rd';
      default: return '${n}th';
    }
  }
}
