import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../services/calendar/calendar_color_service.dart';

/// State notifier for calendar color mode
class CalendarColorModeNotifier extends StateNotifier<CalendarColorMode> {
  static const String _hiveKey = 'calendar_color_mode';
  
  CalendarColorModeNotifier() : super(CalendarColorMode.priority) {
    _loadColorMode();
  }

  /// Load color mode from Hive
  Future<void> _loadColorMode() async {
    final box = await Hive.openBox('preferences');
    final savedMode = box.get(_hiveKey, defaultValue: 'priority') as String;
    
    // Convert string to enum
    final mode = CalendarColorMode.values.firstWhere(
      (e) => e.name == savedMode,
      orElse: () => CalendarColorMode.priority,
    );
    
    state = mode;
  }

  /// Set color mode and save to Hive
  Future<void> setColorMode(CalendarColorMode mode) async {
    state = mode;
    
    final box = await Hive.openBox('preferences');
    await box.put(_hiveKey, mode.name);
  }
}

/// Provider for calendar color mode
final calendarColorModeProvider = 
    StateNotifierProvider<CalendarColorModeNotifier, CalendarColorMode>(
  (ref) => CalendarColorModeNotifier(),
);
