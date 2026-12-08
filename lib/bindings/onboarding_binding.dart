import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../repositories/contracts/account_repository.dart';

// Registers the dependencies required by the onboarding feature.
class OnboardingBinding extends Bindings {
  @override
  void dependencies() {
    // Lazily initializes the onboarding controller when first needed.
    //delay instance creation
    Get.lazyPut<OnboardingController>(
      () => OnboardingController(
        Get.find<AccountRepository>(),
      ), //retrieve the registered repo from driftreobinding
    );
  } //the binding give the account repos instance through the constructor to the controller to work
}
