import '../models/transaction.dart';
import '../models/transaction_type.dart';

final _minSigned64 = -(BigInt.one << 63);
final _maxSigned64 =
    (BigInt.one << 63) -
    BigInt
        .one; //used to define the max annd min values for a signed 64-bit integer, which is the range of values that can be represented by a signed 64-bit integer, used to check if the calculated cents value exceeds this range before returning it as an int.

int signedEffectCents(Transaction transaction) => switch (transaction.type) {
  TransactionType.income => transaction.amountCents,
  TransactionType.expense => -transaction.amountCents,
}; //returns the signed effect of a transaction in cents, where income transactions contribute positively and expense transactions contribute negatively to the overall balance.

int currentBalanceCents({
  required int openingBalanceCents,
  required int lifetimeIncomeCents,
  required int lifetimeExpenseCents,
}) => _checkedCents(
  BigInt.from(openingBalanceCents) +
      BigInt.from(lifetimeIncomeCents) -
      BigInt.from(lifetimeExpenseCents),
);

int monthlyNetCents({
  required int monthlyIncomeCents,
  required int monthlyExpenseCents,
}) => _checkedCents(
  BigInt.from(monthlyIncomeCents) - BigInt.from(monthlyExpenseCents),
);

/// Removing the old effect reverses it. A missing effect contributes zero.
int projectedBalanceCents({
  required int currentCents,
  int oldEffectCents = 0,
  int newEffectCents = 0,
}) => _checkedCents(
  BigInt.from(currentCents) -
      BigInt.from(oldEffectCents) +
      BigInt.from(newEffectCents),
); //when we add or remove a transaction, we can calculate the projected balance by subtracting the old effect and adding the new effect to the current balance. If there is no old effect, it contributes zero to the calculation.
//this approach use one formula instead of two separate formulas for adding and removing transactions, which simplifies the code and reduces the risk of errors.
//it allows us to determine whether a deficit warning is needed by comparing the projected balance to the current balance and checking if it falls below zero.

bool requiresDeficitWarning({
  required int currentCents,
  required int projectedCents,
}) => projectedCents < 0 && projectedCents < currentCents;

// Check after the full calculation, before narrowing to a native int.
int _checkedCents(BigInt cents) {
  if (cents < _minSigned64 || cents > _maxSigned64) {
    throw RangeError('Result $cents cents exceeds the signed 64-bit range.');
  }
  return cents.toInt();
} //calculate using BigInt to avoid overflow, then check if the result is within the signed 64-bit range before returning it as an int.
