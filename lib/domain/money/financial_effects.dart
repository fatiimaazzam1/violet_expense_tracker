import 'package:decimal/decimal.dart';

import '../models/transaction.dart';
import '../models/transaction_type.dart';

//Determine effect of transaction on account balance.
//we use the returned negative value to calculate the projected balance before saving the expense
Decimal signedEffect(Transaction transaction) => switch (transaction.type) {
  TransactionType.income => transaction.amount,
  TransactionType.expense => -transaction.amount,
};

//Current Money that user as in the account
//lifetime because the current balance considers all recorded transaction not just for the current month
//required cause we cannot calculate the current balance when one of these values is missing
Decimal currentBalance({
  required Decimal openingBalance,
  required Decimal lifetimeIncome,
  required Decimal lifetimeExpense,
}) => openingBalance + lifetimeIncome - lifetimeExpense;

//Include calculation of transactions for a specific nmonth
//DAO has a method to filters transactions by month and year, so we can use that to calculate the monthly net
//The repository provides these total and passes them to this method
Decimal monthlyNet({
  required Decimal monthlyIncome,
  required Decimal monthlyExpense,
}) => monthlyIncome - monthlyExpense;

//Calculates what the balance would become before saving the transaction.
//Supports add, edit and delete transaction scenarios.
//We use one reusable formula for adding, editing and deleting transactions, rather than maintaining three separate calculation functions.
//No saving in the database
Decimal projectedBalance({
  required Decimal current,
  Decimal? oldEffect,
  Decimal? newEffect,
}) => current - (oldEffect ?? Decimal.zero) + (newEffect ?? Decimal.zero);
//we reverse the sign of the old effect because we are removing it from the current balance, and we add the new effect because we are adding it to the current balance.

//Determines whether the app should display a deficit warning before saving transaction
bool requiresDeficitWarning({
  required Decimal current,
  required Decimal projected,
}) => projected < Decimal.zero && projected < current;
