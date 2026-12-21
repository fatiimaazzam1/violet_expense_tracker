import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/onboarding_controller.dart';
import '../repositories/errors/repository_exception.dart';
import '../routes/app_routes.dart';

class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key}); //key for distinguishing between widgets

  // Creates the State object associated with WelcomeView.
  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

// Keeps the TextEditingController alive while the screen
// exists and disposes it when the screen is removed.
class _WelcomeViewState extends State<WelcomeView> {
  final _amount = TextEditingController(text: '0.00');
  late final _controller =
      Get.find<
        OnboardingController
      >(); // Retrieves the registered onboarding controller on first use.

  @override
  void dispose() {
    // Release the text controller's resources used by TextEditingController
    _amount.dispose();
    // Complete the parent State's lifecycle cleanup.
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Color roles keep the violet accents readable in light and dark themes.
    final colors = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          // A maximum width keeps the form readable on wider screens.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            // The Scaffold shrinks when the keyboard opens, and the list can scroll in that space.
            child: ListView(
              key: const Key('welcome.scroll'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(width: 12),
                    // The brand name can wrap when there is less space for text.
                    Expanded(
                      child: Text(
                        'Expense Tracker',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Semantics(
                  header: true,
                  child: Text(
                    'Welcome',
                    style: theme.textTheme.headlineLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter the cash you currently have. This will be your opening balance.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Card(
                  margin: EdgeInsets.zero,
                  elevation: 0,
                  color: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: colors.outlineVariant),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Cash opening balance',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Obx(
                          () => TextFormField(
                            key: const Key('welcome.openingBalance'),
                            controller: _amount,
                            // Prevents editing the opening balance while saving.
                            readOnly: _controller.isSaving.value,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Amount (USD)',
                              prefixText: r'$ ',
                              filled: true,
                              fillColor: colors.surface,
                              errorText: _controller.openingBalanceError.value,
                              errorMaxLines: 6,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                          ),
                        ),
                        Obx(() {
                          final error = _controller.saveError.value;
                          if (error == null) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Text(
                              error == RepositoryFailureKind.invalidData
                                  ? 'Saved Cash setup is inconsistent. Please retry.'
                                  : 'Could not save your opening balance. Please retry.',
                              key: const Key('welcome.saveError'),
                              style: TextStyle(color: colors.error),
                            ),
                          );
                        }),
                        const SizedBox(height: 16),
                        Obx(
                          () => FilledButton(
                            key: const Key('welcome.confirmOpeningBalance'),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 52),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                            ),
                            onPressed: _controller.isSaving.value
                                ? null
                                : _confirm,
                            child: _controller.isSaving.value
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      semanticsLabel: 'Saving opening balance',
                                    ),
                                  )
                                : const Text(
                                    'Confirm opening balance',
                                    textAlign: TextAlign.center,
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(
                      Icons.lock_outline,
                      size: 18,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your data stays on this device.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  //Recieves the user input and sends to controller
  Future<void> _confirm() async {
    FocusScope.of(context).unfocus();
    final saved = await _controller.completeOnboarding(_amount.text);
    if (saved && mounted) {
      Get.offAllNamed<void>(AppRoutes.home);
    } //mounted tell us the current lifecycle status <> dispose cleanup after screen is removed
  }
}
