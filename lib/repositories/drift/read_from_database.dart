import 'dart:io';

// Errors coming from database operations running in another isolate.
import 'package:drift/isolate.dart' show DriftRemoteException;

// Errors reported by SQLite.
import 'package:drift/native.dart' show SqliteException;

// Our standardized repository errors and failure types.
import '../errors/repository_exception.dart';

// Executes a one-time database read.
Future<T> readFromDatabase<T>(String operation, Future<T> Function() read) =>
    runDatabaseOperation(operation, read);

// Executes an asynchronous database operation.
// If it fails, delegates error handling to the shared function.
Future<T> runDatabaseOperation<T>(
  String operation,
  Future<T> Function() execute,
) async {
  try {
    return await execute();
  } catch (error, stackTrace) {
    _throwDatabaseError(operation, error, stackTrace);
  }
}

// Shared error handler for Future and Stream operations.
// Never means this function always throws an error
// and never completes normally.
Never _throwDatabaseError(
  String operation,
  Object error,
  StackTrace stackTrace,
) {
  Object? underlying = error;

  // Extract the original cause of a remote database error.
  while (underlying is DriftRemoteException) {
    underlying = underlying.remoteCause;
  }

  // Identify the type of failure.
  final kind = switch (underlying) {
    // Invalid data retrieved from the database.
    FormatException() => RepositoryFailureKind.invalidData,

    // Database access or storage failure.
    _
        when error is DriftRemoteException ||
            underlying is SqliteException ||
            underlying is StateError ||
            underlying is FileSystemException =>
      RepositoryFailureKind.storage,

    // Unexpected error that we do not classify.
    _ => null,
  };

  // Propagate unexpected errors without changing them.
  if (kind == null) {
    Error.throwWithStackTrace(error, stackTrace);
  }

  // Convert recognized errors into RepositoryException
  // while preserving the original stack trace.
  Error.throwWithStackTrace(
    RepositoryException(operation: operation, kind: kind, cause: error),
    stackTrace,
  );
}

// Listens to database changes and forwards each emitted value.
// Uses the shared error handler if a database error occurs.
//recieving a fresh list representing the current database data
Stream<T> watchFromDatabase<T>(
  String operation,
  Stream<T> Function()
  watch, //recieve the ccallback function () => _dao.watchCategories() passed as parameter
  //and execute it inside try
) async* {
  try {
    await for (final data in watch()) {
      yield data;
    }
  } catch (error, stackTrace) {
    _throwDatabaseError(operation, error, stackTrace);
  }
}
