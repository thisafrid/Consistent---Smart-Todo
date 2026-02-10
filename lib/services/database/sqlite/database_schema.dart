/// SQLite Database Schema
/// 
/// Defines all table structures and indexes for the todo app database.
library;

/// Database version - increment when schema changes
const int databaseVersion = 4; // Incremented for notification analytics

/// Database name
const String databaseName = 'todo_database.db';

/// SQL statements to create tables
const String createTasksTable = '''
  CREATE TABLE tasks (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    created_at INTEGER NOT NULL,
    due_date INTEGER,
    due_time_hour INTEGER,
    due_time_minute INTEGER,
    priority INTEGER DEFAULT 0,
    status INTEGER DEFAULT 0,
    tags TEXT,
    estimated_duration_minutes INTEGER,
    recurring_pattern TEXT,
    parent_task_id TEXT,
    sort_order INTEGER DEFAULT 0,
    completed_at INTEGER,
    source_text TEXT,
    project_id TEXT,
    series_id TEXT,
    series_completion_count INTEGER DEFAULT 0,
    original_task_id TEXT,
    snoozed_until INTEGER,
    snooze_count INTEGER DEFAULT 0
  )
''';

const String createProjectsTable = '''
  CREATE TABLE projects (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    color_value INTEGER NOT NULL,
    icon_code_point INTEGER NOT NULL,
    created_at INTEGER NOT NULL,
    is_archived INTEGER DEFAULT 0,
    sort_order INTEGER DEFAULT 0,
    emoji TEXT
  )
''';

const String createSubtasksTable = '''
  CREATE TABLE subtasks (
    id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    is_completed INTEGER DEFAULT 0,
    parent_task_id TEXT NOT NULL,
    created_at INTEGER NOT NULL,
    sort_order INTEGER DEFAULT 0,
    completed_at INTEGER
  )
''';

const String createSettingsTable = '''
  CREATE TABLE settings (
    id INTEGER PRIMARY KEY DEFAULT 1,
    dark_mode INTEGER DEFAULT 0,
    vibration INTEGER DEFAULT 1,
    default_reminder_minutes INTEGER DEFAULT 30,
    default_priority INTEGER DEFAULT 0,
    show_completed_tasks INTEGER DEFAULT 1,
    auto_archive_days INTEGER DEFAULT 7,
    default_snooze_minutes INTEGER DEFAULT 15,
    evening_reminder_hour INTEGER DEFAULT 18,
    morning_reminder_hour INTEGER DEFAULT 9,
    max_snooze_count INTEGER DEFAULT 3
  )
''';

/// Snooze history for analytics
const String createSnoozeHistoryTable = '''
  CREATE TABLE snooze_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    task_id TEXT NOT NULL,
    snoozed_at INTEGER NOT NULL,
    snoozed_until INTEGER NOT NULL,
    duration_minutes INTEGER NOT NULL,
    snooze_number INTEGER NOT NULL
  )
''';

/// Reschedule history for analytics
const String createRescheduleHistoryTable = '''
  CREATE TABLE reschedule_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    task_id TEXT NOT NULL,
    old_due_date INTEGER,
    new_due_date INTEGER,
    rescheduled_at INTEGER NOT NULL,
    option_used TEXT
  )
''';

/// Notification history for analytics dashboard
const String createNotificationHistoryTable = '''
  CREATE TABLE notification_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    task_id TEXT NOT NULL,
    notification_type TEXT,
    shown_at INTEGER NOT NULL,
    action_taken TEXT,
    action_at INTEGER,
    response_time_ms INTEGER
  )
''';

/// SQL statements to create indexes
const List<String> createIndexes = [
  'CREATE INDEX IF NOT EXISTS idx_tasks_due_date ON tasks(due_date)',
  'CREATE INDEX IF NOT EXISTS idx_tasks_status ON tasks(status)',
  'CREATE INDEX IF NOT EXISTS idx_tasks_project_id ON tasks(project_id)',
  'CREATE INDEX IF NOT EXISTS idx_tasks_series_id ON tasks(series_id)',
  'CREATE INDEX IF NOT EXISTS idx_tasks_snoozed ON tasks(snoozed_until)',
  'CREATE INDEX IF NOT EXISTS idx_subtasks_parent ON subtasks(parent_task_id)',
  'CREATE INDEX IF NOT EXISTS idx_snooze_history_task ON snooze_history(task_id)',
  'CREATE INDEX IF NOT EXISTS idx_reschedule_history_task ON reschedule_history(task_id)',
  'CREATE INDEX IF NOT EXISTS idx_notification_history_task ON notification_history(task_id)',
  'CREATE INDEX IF NOT EXISTS idx_notification_history_shown ON notification_history(shown_at)',
];

/// All table creation statements
const List<String> allTables = [
  createTasksTable,
  createProjectsTable,
  createSubtasksTable,
  createSettingsTable,
  createSnoozeHistoryTable,
  createRescheduleHistoryTable,
  createNotificationHistoryTable,
];

/// Migration from v1 to v2 (add snooze columns)
const List<String> migrationV1ToV2 = [
  'ALTER TABLE tasks ADD COLUMN snoozed_until INTEGER',
  'ALTER TABLE tasks ADD COLUMN snooze_count INTEGER DEFAULT 0',
  'ALTER TABLE settings ADD COLUMN default_snooze_minutes INTEGER DEFAULT 15',
  'ALTER TABLE settings ADD COLUMN evening_reminder_hour INTEGER DEFAULT 18',
  'ALTER TABLE settings ADD COLUMN morning_reminder_hour INTEGER DEFAULT 9',
  'ALTER TABLE settings ADD COLUMN max_snooze_count INTEGER DEFAULT 3',
  createSnoozeHistoryTable,
  'CREATE INDEX IF NOT EXISTS idx_tasks_snoozed ON tasks(snoozed_until)',
  'CREATE INDEX IF NOT EXISTS idx_snooze_history_task ON snooze_history(task_id)',
];

/// Migration from v2 to v3 (add reschedule history)
const List<String> migrationV2ToV3 = [
  createRescheduleHistoryTable,
  'CREATE INDEX IF NOT EXISTS idx_reschedule_history_task ON reschedule_history(task_id)',
];

/// Migration from v3 to v4 (add notification analytics)
const List<String> migrationV3ToV4 = [
  createNotificationHistoryTable,
  'CREATE INDEX IF NOT EXISTS idx_notification_history_task ON notification_history(task_id)',
  'CREATE INDEX IF NOT EXISTS idx_notification_history_shown ON notification_history(shown_at)',
];

