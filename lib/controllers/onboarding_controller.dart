import 'package:decimal/decimal.dart';
import 'package:get/get.dart';

import '../domain/money/usd_amount.dart';
import '../repositories/contracts/account_repository.dart';
import '../repositories/errors/repository_exception.dart';

// Receives the account repository through constructor
// injection to remain independent of database storage.
class OnboardingController extends GetxController {
  OnboardingController(this._accounts);

  final AccountRepository _accounts;

  // Tracks whether an onboarding save is in progress.
  final RxBool isSaving = false.obs;
  // Stores the input validation error, if any.
  final RxnString openingBalanceError = RxnString();
  // Stores the repository failure kind, if saving fails.
  final Rxn<RepositoryFailureKind> saveError = Rxn<RepositoryFailureKind>();

  Future<bool> completeOnboarding(String openingBalance) async {
    if (isSaving.value) {
      return false; //this submission not completed successfully
    }
    //if we click twice on continue while the database is saving the openingbalance so issaving is true a
    //and so return false to reject the second request

    openingBalanceError.value =
        null; // Clear previous errors before a new submission.
    saveError.value = null;

    final Decimal amount;
    // Parses and validates the opening balance using domain rules.
    try {
      amount = UsdAmount.parseOpeningBalance(openingBalance);
    } on FormatException {
      openingBalanceError.value =
          'Enter zero or a positive USD amount with up to two decimals.';
      return false;
    } on RangeError {
      openingBalanceError.value = r'Enter an amount up to $999,999,999.99.';
      return false;
    } // Catches domain validation errors and updates the UI error state.

    isSaving.value = true; //saving in progress

    // Initialize the Cash account and return success
    // so the UI can navigate to the Home page.
    try {
      await _accounts.initializeCash(amount);
      return true; //successfully repository completed onboarding
    } on RepositoryException catch (failure) {
      saveError.value = failure.kind;
      return false;
    }
    // Stop the saving state regardless of the result
    finally {
      isSaving.value = false; //saving operation finished
    }
  }
}
