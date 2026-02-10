/// Database Provider
///
/// Provides access to the database service through Riverpod.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database/task_database_service.dart';

/// Provider for the TaskDatabaseService singleton
final taskDatabaseServiceProvider = Provider<TaskDatabaseService>((ref) {
  return TaskDatabaseService.instance;
});
