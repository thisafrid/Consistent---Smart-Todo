/// Recurrence Provider - State management for recurring task operations
/// 
/// Provides:
/// - RecurrenceEngine singleton
/// - Actions for completing recurring tasks
/// - Actions for skipping to next occurrence
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/recurrence/recurrence_engine.dart';

/// Provider for RecurrenceEngine singleton
final recurrenceEngineProvider = Provider<RecurrenceEngine>((ref) {
  return const RecurrenceEngine();
});
