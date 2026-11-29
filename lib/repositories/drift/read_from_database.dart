import 'dart:io';

import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;

import '../repository_exception.dart';

Future<T> readFromDatabase<T>(
  String operation,
  Future<T> Function() read, {
  bool integerAggregate = false,
}) async {
  try {
    return await read();
  } catch (error, stackTrace) {
    Object? underlying = error;
    while (underlying is DriftRemoteException) {
      underlying = underlying.remoteCause;
    }
    final kind = switch (underlying) {
      // SUM reports SQLITE_ERROR (1), a code shared with unrelated errors.
      SqliteException(resultCode: 1, message: 'integer overflow')
          when integerAggregate =>
        RepositoryFailureKind.aggregateOverflow,
      _
          when error is DriftRemoteException ||
              underlying is SqliteException ||
              underlying is StateError ||
              underlying is FileSystemException =>
        RepositoryFailureKind.storage,
      _ => null,
    };
    if (kind == null) rethrow;

    Error.throwWithStackTrace(
      RepositoryException(operation: operation, kind: kind, cause: error),
      stackTrace,
    );
  }
}
