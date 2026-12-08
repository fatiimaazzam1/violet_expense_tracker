import 'package:drift/drift.dart'; //Provides core database functionality, including QueryExecutor.
import 'package:drift_flutter/drift_flutter.dart'; //provides Flutter-specific database functionality, including the ability to open a database connection on mobile platforms.

QueryExecutor openAppDatabaseConnection() =>
    driftDatabase(name: 'violet_expense_tracker');

//QueryExecutor is an abstraction to eecutes database operations.

//driftDatabase is a function that creates a QueryExecutor for the app's database. It takes a name parameter, which specifies the name of the database file.
