import 'dart:io';

import 'package:drift/isolate.dart'
    show
        DriftRemoteException; //isolate query execution so database operation never block the ui
//database query fails so controller catch it then rebuild obx so UI can continue if the controller catches the exception
import 'package:drift/native.dart'
    show
        SqliteException; //failure reported by sqlitself //failurekind.storage classified by repository

import '../errors/repository_exception.dart';

Future<T> readFromDatabase<T>(String operation, Future<T> Function() read) =>
    runDatabaseOperation(operation, read);

// Preserves the original stack trace when wrapping an error
// in a RepositoryException to make debugging easier.
Future<T> runDatabaseOperation<T>(
  String operation,
  Future<T> Function() execute,
) async {
  try {
    return await execute();
  } catch (error, stackTrace) {
    Object? underlying = error;

    // Extracts the underlying cause of remote database errors.
    while (underlying is DriftRemoteException) {
      underlying = underlying.remoteCause;
    }

    final kind = switch (underlying) {
      // Handles invalid persisted values during decoding.
      FormatException() => RepositoryFailureKind.invalidData,

      // Handles database access and storage failures.
      _
          when error is DriftRemoteException ||
              underlying is SqliteException ||
              underlying is StateError ||
              underlying is FileSystemException =>
        RepositoryFailureKind.storage,

      _ => null,
    };

    // Propagates unexpected errors unchanged.
    if (kind == null) rethrow;

    // Standardizes recognized repository failures.
    Error.throwWithStackTrace(
      RepositoryException(operation: operation, kind: kind, cause: error),
      stackTrace,
    );
  }
}
