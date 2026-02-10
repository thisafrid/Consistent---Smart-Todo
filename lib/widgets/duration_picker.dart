/// Duration Picker Widget
///
/// A widget for selecting estimated task duration with preset options.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../utils/smooth_bottom_sheet.dart';

/// Picker for estimated task duration
class DurationPicker extends StatelessWidget {
  final Duration? selectedDuration;
  final ValueChanged<Duration?> onDurationChanged;

  const DurationPicker({
    super.key,
    required this.selectedDuration,
    required this.onDurationChanged,
  });

  static const List<Duration> presets = [
    Duration(minutes: 15),
    Duration(minutes: 30),
    Duration(minutes: 45),
    Duration(hours: 1),
    Duration(hours: 2),
    Duration(hours: 4),
  ];

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);
      if (minutes > 0) {
        return '${hours}h ${minutes}m';
      }
      return '${hours}h';
    }
    return '${duration.inMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Preset chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            // Clear option if duration is set
            if (selectedDuration != null)
              _DurationChip(
                label: 'Clear',
                icon: Icons.close,
                isSelected: false,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onDurationChanged(null);
                },
              ),
            
            // Preset durations
            ...presets.map((duration) {
              final isSelected = selectedDuration == duration;
              return _DurationChip(
                label: _formatDuration(duration),
                isSelected: isSelected,
                onTap: () {
                  HapticFeedback.selectionClick();
                  onDurationChanged(duration);
                },
              );
            }),
            
            // Custom option
            _DurationChip(
              label: 'Custom',
              icon: Icons.edit_outlined,
              isSelected: selectedDuration != null && 
                         !presets.contains(selectedDuration),
              onTap: () => _showCustomPicker(context),
            ),
          ],
        ),
        
        // Display selected duration
        if (selectedDuration != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 18,
                  color: primaryColor,
                ),
                const SizedBox(width: 8),
                Text(
                  'Estimated: ${_formatDuration(selectedDuration!)}',
                  style: TextStyle(
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void _showCustomPicker(BuildContext context) {
    int hours = selectedDuration?.inHours ?? 0;
    int minutes = (selectedDuration?.inMinutes ?? 0).remainder(60);
    
    SmoothBottomSheet.show(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _CustomDurationSheet(
        initialHours: hours,
        initialMinutes: minutes,
        onConfirm: (h, m) {
          final duration = Duration(hours: h, minutes: m);
          if (duration.inMinutes > 0) {
            onDurationChanged(duration);
          } else {
            onDurationChanged(null);
          }
          Navigator.pop(context);
        },
      ),
    );
  }
}

class _DurationChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _DurationChip({
    required this.label,
    this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? primaryColor.withValues(alpha: isDark ? 0.3 : 0.15)
              : isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? primaryColor
                : isDark
                    ? Colors.white.withValues(alpha: 0.1)
                    : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 16,
                color: isSelected
                    ? primaryColor
                    : isDark
                        ? Colors.white70
                        : Colors.grey.shade700,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                color: isSelected
                    ? primaryColor
                    : isDark
                        ? Colors.white70
                        : Colors.grey.shade700,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomDurationSheet extends StatefulWidget {
  final int initialHours;
  final int initialMinutes;
  final void Function(int hours, int minutes) onConfirm;

  const _CustomDurationSheet({
    required this.initialHours,
    required this.initialMinutes,
    required this.onConfirm,
  });

  @override
  State<_CustomDurationSheet> createState() => _CustomDurationSheetState();
}

class _CustomDurationSheetState extends State<_CustomDurationSheet> {
  late int _hours;
  late int _minutes;

  @override
  void initState() {
    super.initState();
    _hours = widget.initialHours;
    _minutes = widget.initialMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            
            const SizedBox(height: 20),
            
            Text(
              'Custom Duration',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Hours and minutes pickers
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Hours
                Column(
                  children: [
                    Text(
                      'Hours',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _NumberPicker(
                      value: _hours,
                      minValue: 0,
                      maxValue: 12,
                      onChanged: (value) => setState(() => _hours = value),
                    ),
                  ],
                ),
                
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    ':',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                ),
                
                // Minutes
                Column(
                  children: [
                    Text(
                      'Minutes',
                      style: TextStyle(
                        color: isDark ? Colors.white54 : Colors.grey.shade600,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _NumberPicker(
                      value: _minutes,
                      minValue: 0,
                      maxValue: 55,
                      step: 5,
                      onChanged: (value) => setState(() => _minutes = value),
                    ),
                  ],
                ),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Confirm button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => widget.onConfirm(_hours, _minutes),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Set Duration',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            
            SizedBox(height: MediaQuery.of(context).padding.bottom + 8),
          ],
        ),
      ),
    );
  }
}

class _NumberPicker extends StatelessWidget {
  final int value;
  final int minValue;
  final int maxValue;
  final int step;
  final ValueChanged<int> onChanged;

  const _NumberPicker({
    required this.value,
    required this.minValue,
    required this.maxValue,
    this.step = 1,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // Increment button
          IconButton(
            onPressed: value < maxValue
                ? () => onChanged((value + step).clamp(minValue, maxValue))
                : null,
            icon: const Icon(Icons.keyboard_arrow_up),
            color: isDark ? Colors.white70 : Colors.grey.shade700,
          ),
          
          // Value
          SizedBox(
            width: 60,
            child: Text(
              value.toString().padLeft(2, '0'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
          ),
          
          // Decrement button
          IconButton(
            onPressed: value > minValue
                ? () => onChanged((value - step).clamp(minValue, maxValue))
                : null,
            icon: const Icon(Icons.keyboard_arrow_down),
            color: isDark ? Colors.white70 : Colors.grey.shade700,
          ),
        ],
      ),
    );
  }
}

/// Compact duration display badge
class DurationBadge extends StatelessWidget {
  final Duration duration;

  const DurationBadge({
    super.key,
    required this.duration,
  });

  String _formatDuration(Duration duration) {
    if (duration.inHours > 0) {
      final hours = duration.inHours;
      final minutes = duration.inMinutes.remainder(60);
      if (minutes > 0) {
        return '${hours}h ${minutes}m';
      }
      return '${hours}h';
    }
    return '${duration.inMinutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 12,
            color: isDark ? Colors.white70 : Colors.grey.shade700,
          ),
          const SizedBox(width: 4),
          Text(
            _formatDuration(duration),
            style: TextStyle(
              color: isDark ? Colors.white70 : Colors.grey.shade700,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
