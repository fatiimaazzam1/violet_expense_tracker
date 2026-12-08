import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:violet_expense_tracker/controllers/onboarding_controller.dart';
import 'package:violet_expense_tracker/domain/models/account.dart';
import 'package:violet_expense_tracker/repositories/contracts/account_repository.dart';
import 'package:violet_expense_tracker/repositories/errors/repository_exception.dart';

void main() {
  test('invalid opening text never calls the repository', () async {
    final repository = _FakeAccountRepository();
    final controller = OnboardingController(repository);

    for (final input in ['', '-0.01', 'NaN', '0.001', '1000000000.00']) {
      expect(await controller.completeOnboarding(input), isFalse);
      expect(controller.openingBalanceError.value, isNotNull);
      expect(controller.isSaving.value, isFalse);
    }
    expect(repository.confirmations, isEmpty);
  });

  test('confirmed zero saves once while the first call is pending', () async {
    final repository = _FakeAccountRepository();
    final controller = OnboardingController(repository);
    final saving = controller.completeOnboarding('0.00');

    expect(controller.isSaving.value, isTrue);
    expect(await controller.completeOnboarding('5'), isFalse);
    repository.finish(Decimal.zero);
    expect(await saving, isTrue);
    expect(repository.confirmations, [Decimal.zero]);
    expect(controller.isSaving.value, isFalse);
  });

  test(
    'a repository failure clears busy state and a retry can succeed',
    () async {
      final repository = _FakeAccountRepository();
      final controller = OnboardingController(repository);
      final saving = controller.completeOnboarding('12.34');
      repository.pending.completeError(
        const RepositoryException(
          operation: 'initializeCash',
          kind: RepositoryFailureKind.storage,
          cause: 'Simulated write failure',
        ),
      );

      expect(await saving, isFalse);
      expect(controller.saveError.value, RepositoryFailureKind.storage);
      expect(controller.isSaving.value, isFalse);

      final retry = controller.completeOnboarding('12.34');
      expect(controller.saveError.value, isNull);
      repository.finish(Decimal.parse('12.34'));
      expect(await retry, isTrue);
      expect(repository.confirmations, [
        Decimal.parse('12.34'),
        Decimal.parse('12.34'),
      ]);
    },
  );
}

class _FakeAccountRepository implements AccountRepository {
  final confirmations = <Decimal>[];
  late Completer<Account> pending;

  @override
  Future<Account?> findCash() async => null;

  @override
  Future<Account?> readInitializedCash() async => null;

  @override
  Future<Account> initializeCash(Decimal openingBalance) {
    confirmations.add(openingBalance);
    pending = Completer<Account>();
    return pending.future;
  }

  void finish(Decimal amount) => pending.complete(
    Account(
      id: 'cash',
      name: 'Cash',
      type: AccountType.cash,
      openingBalance: amount,
    ),
  );
}
