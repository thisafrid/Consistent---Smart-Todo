/// Custom exceptions for database operations
library;

/// Base exception for all database-related errors
class DatabaseException implements Exception {
  final String message;
  final dynamic originalError;
  final StackTrace? stackTrace;

  DatabaseException(
    this.message, {
    this.originalError,
    this.stackTrace,
  });

  @override
  String toString() {
    if (originalError != null) {
      return 'DatabaseException: $message\nCaused by: $originalError';
    }
    return 'DatabaseException: $message';
  }
}

/// Exception thrown when database initialization fails
class DatabaseInitException extends DatabaseException {
  DatabaseInitException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  @override
  String toString() {
    if (originalError != null) {
      return 'DatabaseInitException: $message\nCaused by: $originalError';
    }
    return 'DatabaseInitException: $message';
  }
}

/// Exception thrown when a write operation fails
class DatabaseWriteException extends DatabaseException {
  DatabaseWriteException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  @override
  String toString() {
    if (originalError != null) {
      return 'DatabaseWriteException: $message\nCaused by: $originalError';
    }
    return 'DatabaseWriteException: $message';
  }
}

/// Exception thrown when a read operation fails
class DatabaseReadException extends DatabaseException {
  DatabaseReadException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  @override
  String toString() {
    if (originalError != null) {
      return 'DatabaseReadException: $message\nCaused by: $originalError';
    }
    return 'DatabaseReadException: $message';
  }
}

/// Exception thrown when database corruption is detected
class DatabaseCorruptionException extends DatabaseException {
  DatabaseCorruptionException(
    super.message, {
    super.originalError,
    super.stackTrace,
  });

  @override
  String toString() {
    if (originalError != null) {
      return 'DatabaseCorruptionException: $message\nCaused by: $originalError';
    }
    return 'DatabaseCorruptionException: $message';
  }
}
