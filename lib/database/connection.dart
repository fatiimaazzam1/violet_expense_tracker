import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

QueryExecutor openAppDatabaseConnection() =>
    driftDatabase(name: 'violet_expense_tracker');
