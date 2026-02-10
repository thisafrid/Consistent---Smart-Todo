import 'package:flutter/material.dart';
import '../../models/recurring_pattern.dart';
import '../../utils/smooth_bottom_sheet.dart';
import 'quick_add_theme.dart';

class GoogleRecurrencePicker extends StatefulWidget {
  final RecurringPattern? initialPattern;
  final DateTime startDate;

  const GoogleRecurrencePicker({
    super.key,
    this.initialPattern,
    required this.startDate,
  });

  static Future<Map<String, dynamic>?> show(BuildContext context, {
    RecurringPattern? initialPattern,
    required DateTime startDate,
  }) {
    return SmoothBottomSheet.show<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.white,
      // Shape is handled by SmoothBottomSheet? No, SmoothBottomSheet makes it transparent.
      // So I need to ensure the child has the decoration or I pass it to the builder.
      // SmoothBottomSheet builder expects context.
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: GoogleRecurrencePicker(
          initialPattern: initialPattern,
          startDate: startDate,
        ),
      ),
    );
  }

  @override
  State<GoogleRecurrencePicker> createState() => _GoogleRecurrencePickerState();
}

class _GoogleRecurrencePickerState extends State<GoogleRecurrencePicker> {
  late int _interval;
  late RecurrenceType _frequency;
  late List<Weekday> _weekdays;
  late RecurrenceEndCondition _endCondition;
  late DateTime _startDate; // Local mutable start date
  DateTime? _endDate;
  int _occurrences = 13;
  
  // For "Set time"
  TimeOfDay? _time;
  
  late TextEditingController _intervalController;
  late TextEditingController _occurrencesController;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    final p = widget.initialPattern;
    if (p != null) {
      _interval = p.interval;
      _frequency = p.type;
      _weekdays = List.from(p.weekdays);
      _endCondition = p.endCondition;
      _endDate = p.endDate;
      _occurrences = p.maxOccurrences ?? 13;
    } else {
      _interval = 1;
      _frequency = RecurrenceType.weekly;
      _weekdays = [Weekday.values[_startDate.weekday - 1]];
      _endCondition = RecurrenceEndCondition.never;
      _endDate = null;
    }
    
    _intervalController = TextEditingController(text: _interval.toString());
    _occurrencesController = TextEditingController(text: _occurrences.toString());
  }
  
  @override
  void dispose() {
    _intervalController.dispose();
    _occurrencesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        top: 16,
        left: 16,
        right: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                const Text(
                  'Repeats',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // Build pattern and return
                    final pattern = RecurringPattern(
                      type: _frequency,
                      interval: _interval,
                      weekdays: _weekdays,
                      endCondition: _endCondition,
                      endDate: _endDate,
                      maxOccurrences: _endCondition == RecurrenceEndCondition.afterCount ? _occurrences : null,
                    );
                    Navigator.pop(context, {
                      'pattern': pattern,
                      'startDate': _startDate,
                      'time': _time,
                    });
                  },
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Every [1] [week]
            const Text('Every', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            Row(
              children: [
                // Interval Input (Box)
                SizedBox(
                  width: 60,
                  child: TextField(
                    controller: _intervalController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                      isDense: true,
                    ),
                    onChanged: (val) {
                      final n = int.tryParse(val);
                      if (n != null && n > 0) {
                        // Don't call setState to avoid rebuilding the TextField and messing with cursor/selection
                        // Just update the variable
                        _interval = n;
                        // But if we need other UI to update based on _interval (e.g. "week" vs "weeks") we might need setState.
                        // Currently "week" label is static in dropdown items "week".
                        // Logic for "weeks" plural is not in dropdown items I see here (just 'week').
                        // If I need to update UI, I should use setState but KEEP controller.
                        // Since controller is persistent, setState is safe.
                        // But I originally saw "selection = TextSelection..." in build.
                        // I removed that line in this replacement.
                        // So cursor stays where user puts it.
                      }
                    },
                  ),
                ),
                const SizedBox(width: 8),
                // Frequency Dropdown (Box)
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade400),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<RecurrenceType>(
                        value: _frequency,
                        items: const [
                          DropdownMenuItem(value: RecurrenceType.daily, child: Text('day')),
                          DropdownMenuItem(value: RecurrenceType.weekly, child: Text('week')),
                          DropdownMenuItem(value: RecurrenceType.monthly, child: Text('month')),
                          DropdownMenuItem(value: RecurrenceType.yearly, child: Text('year')),
                        ],
                        onChanged: (val) {
                          if (val != null) setState(() => _frequency = val);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Weekday Bubbles (only if weekly)
            if (_frequency == RecurrenceType.weekly)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: Weekday.values.map((d) {
                  final isSelected = _weekdays.contains(d);
                  final label = d.toString().split('.').last[0].toUpperCase();
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        if (isSelected) {
                          if (_weekdays.length > 1) _weekdays.remove(d);
                        } else {
                          _weekdays.add(d);
                        }
                      });
                    },
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSelected ? Colors.grey[700] : Colors.transparent,
                        border: Border.all(color: Colors.grey),
                      ),
                      child: Center(
                        child: Text(
                          label,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            
            if (_frequency == RecurrenceType.weekly)
              const SizedBox(height: 16),

            // Set time box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400),
                borderRadius: BorderRadius.circular(4),
              ),
              child: GestureDetector(
                onTap: () async {
                  final t = await showTimePicker(context: context, initialTime: _time ?? TimeOfDay.now());
                  if (t != null) setState(() => _time = t);
                },
                child: Text(
                  _time?.format(context) ?? 'Set time',
                  style: TextStyle(
                    color: _time == null ? Colors.grey[700] : Colors.black,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
             
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 24),
            
            // Starts
            const Text('Starts', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () async {
                 final picked = await showDatePicker(
                   context: context,
                   initialDate: _startDate,
                   firstDate: DateTime.now().subtract(const Duration(days: 365)),
                   lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
                 );
                 if (picked != null) {
                   setState(() => _startDate = picked);
                 }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  "${_monthName(_startDate.month)} ${_startDate.day}",
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Ends
            const Text('Ends', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            
            _buildEndOption(RecurrenceEndCondition.never, 'Never'),
            const SizedBox(height: 12),
            
            Row(
              children: [
                Radio<RecurrenceEndCondition>(
                  value: RecurrenceEndCondition.untilDate,
                  groupValue: _endCondition,
                  onChanged: (v) => setState(() => _endCondition = v!),
                ),
                const Text('On   '),
                Expanded(
                  child: GestureDetector(
                     onTap: () async {
                       setState(() => _endCondition = RecurrenceEndCondition.untilDate);
                       final d = await showDatePicker(
                         context: context, 
                         initialDate: _endDate ?? widget.startDate.add(const Duration(days: 90)),
                         firstDate: widget.startDate, 
                         lastDate: DateTime(2030)
                       );
                       if (d != null) setState(() => _endDate = d);
                     },
                     child: Container(
                       padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                       decoration: BoxDecoration(
                         border: Border.all(color: Colors.grey.shade400),
                         borderRadius: BorderRadius.circular(4),
                       ),
                       child: Text(
                         _endDate != null 
                           ? "${_monthName(_endDate!.month)} ${_endDate!.day}, ${_endDate!.year}" 
                           : "Select date",
                       ),
                     ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            Row(
              children: [
                 Radio<RecurrenceEndCondition>(
                  value: RecurrenceEndCondition.afterCount,
                  groupValue: _endCondition,
                  onChanged: (v) => setState(() => _endCondition = v!),
                ),
                const Text('After '),
                SizedBox(
                width: 60,
                child: TextField(
                  // enabled: true, // Default
                  controller: _occurrencesController,
                  onTap: () {
                    if (_endCondition != RecurrenceEndCondition.afterCount) {
                      setState(() => _endCondition = RecurrenceEndCondition.afterCount);
                    }
                  },
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(vertical: 12),
                    isDense: true,
                  ),
                  onChanged: (v) {
                     final n = int.tryParse(v);
                     if (n != null) {
                       _occurrences = n;
                       if (_endCondition != RecurrenceEndCondition.afterCount) {
                          setState(() => _endCondition = RecurrenceEndCondition.afterCount);
                       }
                     }
                  },
                ),
              ),
                const Text(' occurrences'),
              ],
            ),
            
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildEndOption(RecurrenceEndCondition condition, String label) {
    return Row(
      children: [
        Radio<RecurrenceEndCondition>(
          value: condition,
          groupValue: _endCondition,
          onChanged: (v) => setState(() => _endCondition = v!),
        ),
        Text(label),
      ],
    );
  }
  
  String _monthName(int m) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[m-1];
  }
}
