import 'package:flutter/material.dart';

/// Add and history filters share the same local calendar and past-year range.
Future<DateTime?> pickTransactionDate(
  BuildContext context, {
  required String helpText,
  DateTime? initialDate,
}) {
  final today = DateUtils.dateOnly(DateTime.now());
  final initial = initialDate ?? today;
  return showDatePicker(
    context: context,
    initialDate: initial.isAfter(today) ? today : initial,
    firstDate: DateTime(1),
    lastDate: today,
    helpText: helpText,
  );
}
