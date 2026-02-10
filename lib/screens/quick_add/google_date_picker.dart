import 'package:flutter/material.dart';
import '../../models/recurring_pattern.dart';
import '../../models/task.dart'; // For TaskPriority if needed, or just standard
import 'google_recurrence_picker.dart';

class GoogleDatePicker extends StatefulWidget {
  final DateTime? initialDate;
  final TimeOfDay? initialTime;
  final RecurringPattern? initialRecurrence;

  const GoogleDatePicker({
    super.key,
    this.initialDate,
    this.initialTime,
    this.initialRecurrence,
  });

  static Future<Map<String, dynamic>?> show(BuildContext context, {
    DateTime? initialDate,
    TimeOfDay? initialTime,
    RecurringPattern? initialRecurrence,
  }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: SingleChildScrollView( // Allow scrolling if height issues
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: GoogleDatePicker(
              initialDate: initialDate,
              initialTime: initialTime,
              initialRecurrence: initialRecurrence,
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<GoogleDatePicker> createState() => _GoogleDatePickerState();
}

class _GoogleDatePickerState extends State<GoogleDatePicker> {
  late DateTime _selectedDate;
  TimeOfDay? _selectedTime;
  RecurringPattern? _recurrence;

  @override
  void initState() {
    super.initState();
    _selectedDate = widget.initialDate ?? DateTime.now();
    _selectedTime = widget.initialTime;
    _recurrence = widget.initialRecurrence;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Calendar
        SizedBox(
          height: 360,
          child: CalendarDatePicker(
            initialDate: _selectedDate,
            firstDate: DateTime.now().subtract(const Duration(days: 365)),
            lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
            onDateChanged: (date) {
              setState(() => _selectedDate = date);
            },
          ),
        ),
        
        const Divider(height: 1),

        // Set Time
        ListTile(
          leading: const Icon(Icons.access_time),
          title: Text(_selectedTime?.format(context) ?? 'Set time'),
          trailing: _selectedTime != null 
              ? IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => setState(() => _selectedTime = null),
                )
              : null,
          onTap: () async {
            final t = await showTimePicker(
              context: context,
              initialTime: _selectedTime ?? TimeOfDay.now(),
            );
            if (t != null) setState(() => _selectedTime = t);
          },
        ),
        
        const Divider(height: 1, indent: 56), // Indent to match text

        // Repeat
        ListTile(
            leading: const Icon(Icons.repeat),
            title: Text(_formatRecurrence(_recurrence) ?? 'Repeat'),
            trailing: const Icon(Icons.keyboard_arrow_right),
            onTap: () async {
              final result = await GoogleRecurrencePicker.show(
                context, 
                initialPattern: _recurrence,
                startDate: _selectedDate,
              );
              if (result != null) {
                setState(() {
                  _recurrence = result['pattern'] as RecurringPattern?;
                  if (result['startDate'] != null) {
                     _selectedDate = result['startDate'] as DateTime;
                  }
                  if (result['time'] != null) {
                     _selectedTime = result['time'] as TimeOfDay?;
                  }
                });
              }
            },
        ),
        
        const Divider(height: 1),
        
        // Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () {
                  Navigator.pop(context, {
                    'date': _selectedDate,
                    'time': _selectedTime,
                    'recurrence': _recurrence,
                  });
                },
                child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  String? _formatRecurrence(RecurringPattern? p) {
    if (p == null) return null;
    if (p.type == RecurrenceType.daily && p.interval == 1) return 'Daily';
    if (p.type == RecurrenceType.weekly && p.interval == 1) return 'Weekly';
    return 'Custom...'; // Simplified for preview
  }
}
