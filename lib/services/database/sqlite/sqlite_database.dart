/// SQLite Database Service
/// 
/// Core database singleton that manages database lifecycle.
/// Works across isolates - key benefit over Hive!
library;

import 'dart:developer' as developer;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'database_schema.dart';

/// Singleton database service for SQLite
class SQLiteDatabase {
  SQLiteDatabase._();
  static final SQLiteDatabase instance = SQLiteDatabase._();

  Database? _database;
  bool _isInitialized = false;

  /// Get the database instance
  /// 
  /// Automatically initializes if not already done.
  Future<Database> get database async {
    if (_database != null && _isInitialized) {
      return _database!;
    }
    _database = await _initDatabase();
    _isInitialized = true;
    return _database!;
  }

  /// Check if database is initialized
  bool get isInitialized => _isInitialized;

  /// Initialize the database
  Future<Database> _initDatabase() async {
    developer.log('Initializing SQLite database...', name: 'SQLiteDatabase');

    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, databaseName);

    developer.log('Database path: $path', name: 'SQLiteDatabase');

    final db = await openDatabase(
      path,
      version: databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onOpen: (db) {
        developer.log('Database opened successfully', name: 'SQLiteDatabase');
      },
    );

    return db;
  }

  /// Create tables on first run
  Future<void> _onCreate(Database db, int version) async {
    developer.log('Creating database tables (version $version)', name: 'SQLiteDatabase');

    // Create all tables
    for (final table in allTables) {
      await db.execute(table);
    }

    // Create indexes
    for (final index in createIndexes) {
      await db.execute(index);
    }

    developer.log('Database tables created successfully', name: 'SQLiteDatabase');
  }

  /// Handle database upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    developer.log(
      'Upgrading database from v$oldVersion to v$newVersion',
      name: 'SQLiteDatabase',
    );

    // Migration from v1 to v2: Add snooze support
    if (oldVersion < 2) {
      developer.log('Running migration v1 → v2 (snooze support)', name: 'SQLiteDatabase');
      for (final migration in migrationV1ToV2) {
        try {
          await db.execute(migration);
        } catch (e) {
          // Column/table may already exist if partial migration
          developer.log('Migration step skipped (may exist): $e', name: 'SQLiteDatabase');
        }
      }
      developer.log('Migration v1 → v2 complete', name: 'SQLiteDatabase');
    }

    // Migration from v2 to v3: Add reschedule history
    if (oldVersion < 3) {
      developer.log('Running migration v2 → v3 (reschedule support)', name: 'SQLiteDatabase');
      for (final migration in migrationV2ToV3) {
        try {
          await db.execute(migration);
        } catch (e) {
          developer.log('Migration step skipped (may exist): $e', name: 'SQLiteDatabase');
        }
      }
      developer.log('Migration v2 → v3 complete', name: 'SQLiteDatabase');
    }

    // Migration from v3 to v4: Add notification analytics
    if (oldVersion < 4) {
      developer.log('Running migration v3 → v4 (notification analytics)', name: 'SQLiteDatabase');
      for (final migration in migrationV3ToV4) {
        try {
          await db.execute(migration);
        } catch (e) {
          developer.log('Migration step skipped (may exist): $e', name: 'SQLiteDatabase');
        }
      }
      developer.log('Migration v3 → v4 complete', name: 'SQLiteDatabase');
    }
  }

  /// Close the database
  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
      _isInitialized = false;
      developer.log('Database closed', name: 'SQLiteDatabase');
    }
  }

  /// Delete the database (for testing/reset)
  Future<void> deleteDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, databaseName);
    
    await close();
    await databaseFactory.deleteDatabase(path);
    
    developer.log('Database deleted', name: 'SQLiteDatabase');
  }
}
