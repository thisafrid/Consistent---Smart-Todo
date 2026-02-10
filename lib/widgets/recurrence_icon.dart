/// Recurrence Icon Widget - Shows recurring task indicator
/// 
/// Displays a recurring icon with tooltip showing the pattern description.
/// Used in task lists and task details screens.
library;

import 'package:flutter/material.dart';
import '../models/recurring_pattern.dart';

/// Widget showing a recurrence indicator icon
class RecurrenceIcon extends StatelessWidget {
  final RecurringPattern pattern;
  final double size;
  final Color? color;
  final bool showLabel;

  const RecurrenceIcon({
    super.key,
    required this.pattern,
    this.size = 16,
    this.color,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final iconColor = color ?? (isDark ? Colors.grey[400] : Colors.grey[600]);

    final widget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.repeat,
          size: size,
          color: iconColor,
        ),
        if (showLabel) ...[
          const SizedBox(width: 4),
          Text(
            _getShortLabel(),
            style: TextStyle(
              fontSize: size * 0.75,
              color: iconColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );

    return Tooltip(
      message: pattern.toHumanReadable(),
      child: widget,
    );
  }

  String _getShortLabel() {
    switch (pattern.type) {
      case RecurrenceType.daily:
        return pattern.interval == 1 ? 'Daily' : 'Every ${pattern.interval}d';
      case RecurrenceType.weekly:
        if (pattern.weekdays.length == 5 && 
            !pattern.weekdays.contains(Weekday.saturday) &&
            !pattern.weekdays.contains(Weekday.sunday)) {
          return 'Weekdays';
        }
        if (pattern.weekdays.length == 2 &&
            pattern.weekdays.contains(Weekday.saturday) &&
            pattern.weekdays.contains(Weekday.sunday)) {
          return 'Weekends';
        }
        return pattern.interval == 1 ? 'Weekly' : 'Every ${pattern.interval}w';
      case RecurrenceType.monthly:
        return pattern.interval == 1 ? 'Monthly' : 'Every ${pattern.interval}mo';
      case RecurrenceType.yearly:
        return pattern.interval == 1 ? 'Yearly' : 'Every ${pattern.interval}y';
      case RecurrenceType.custom:
        return 'Custom';
    }
  }
}

/// Badge showing recurrence pattern
class RecurrenceBadge extends StatelessWidget {
  final RecurringPattern pattern;
  final Color? backgroundColor;
  final Color? textColor;

  const RecurrenceBadge({
    super.key,
    required this.pattern,
    this.backgroundColor,
    this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = backgroundColor ?? 
        (isDark ? Colors.blue.withOpacity(0.2) : Colors.blue.withOpacity(0.1));
    final fgColor = textColor ?? 
        (isDark ? Colors.blue[300] : Colors.blue[700]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.repeat,
            size: 12,
            color: fgColor,
          ),
          const SizedBox(width: 4),
          Text(
            _getLabel(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }

  String _getLabel() {
    switch (pattern.type) {
      case RecurrenceType.daily:
        return 'Daily';
      case RecurrenceType.weekly:
        return 'Weekly';
      case RecurrenceType.monthly:
        return 'Monthly';
      case RecurrenceType.yearly:
        return 'Yearly';
      case RecurrenceType.custom:
        return 'Custom';
    }
  }
}

/// Recurrence summary tile for task details
class RecurrenceTile extends StatelessWidget {
  final RecurringPattern? pattern;
  final VoidCallback? onTap;
  final VoidCallback? onClear;

  const RecurrenceTile({
    super.key,
    this.pattern,
    this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final hasPattern = pattern != null;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: hasPattern
              ? theme.colorScheme.primary.withOpacity(0.1)
              : isDark ? Colors.grey[800] : Colors.grey[100],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(
          Icons.repeat,
          size: 20,
          color: hasPattern 
              ? theme.colorScheme.primary
              : isDark ? Colors.grey[500] : Colors.grey[600],
        ),
      ),
      title: Text(
        hasPattern ? pattern!.toHumanReadable() : 'Does not repeat',
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w500,
          color: hasPattern 
              ? (isDark ? Colors.white : Colors.black87)
              : (isDark ? Colors.grey[500] : Colors.grey[600]),
        ),
      ),
      subtitle: hasPattern && pattern!.endCondition != RecurrenceEndCondition.never
          ? Text(
              _getEndConditionText(),
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey[500] : Colors.grey[600],
              ),
            )
          : null,
      trailing: hasPattern
          ? IconButton(
              icon: Icon(
                Icons.close,
                size: 18,
                color: isDark ? Colors.grey[500] : Colors.grey[600],
              ),
              onPressed: onClear,
              splashRadius: 20,
            )
          : Icon(
              Icons.chevron_right,
              color: isDark ? Colors.grey[600] : Colors.grey[400],
            ),
      onTap: onTap,
    );
  }

  String _getEndConditionText() {
    if (pattern == null) return '';
    
    switch (pattern!.endCondition) {
      case RecurrenceEndCondition.never:
        return '';
      case RecurrenceEndCondition.afterCount:
        return 'Ends after ${pattern!.maxOccurrences} times';
      case RecurrenceEndCondition.untilDate:
        if (pattern!.endDate != null) {
          return 'Ends ${_formatDate(pattern!.endDate!)}';
        }
        return '';
      case RecurrenceEndCondition.afterCompletion:
        return 'Based on completion';
    }
  }

  String _formatDate(DateTime date) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                   'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}
