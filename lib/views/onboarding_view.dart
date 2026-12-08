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
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ListView(
              key: const Key('welcome.scroll'),
              padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Icon(
                      Icons.account_balance_wallet_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Violet Expense Tracker',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 34),
                _WelcomeIllustration(theme: theme),
                const SizedBox(height: 30),
                Text(
                  'SIMPLE · PRIVATE · OFFLINE',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Know where your money goes.',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'A simple way to track your daily spending, organize expenses, and understand your month.',
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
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
                      labelText: 'Cash opening balance (USD)',
                      prefixText: r'$ ',
                      prefixIcon: const Icon(Icons.payments_outlined),
                      errorText: _controller.openingBalanceError.value,
                      errorMaxLines: 2,
                      border: const OutlineInputBorder(),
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
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                Obx(
                  () => FilledButton(
                    key: const Key('welcome.confirmOpeningBalance'),
                    onPressed: _controller.isSaving.value ? null : _confirm,
                    child: _controller.isSaving.value
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Confirm opening balance'),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Your data stays on this device.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall,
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

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: <Widget>[
          _WelcomeCard(
            label: 'This month',
            value: r'$157.90',
            icon: Icons.insights_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              const Expanded(
                child: _WelcomeCard(
                  label: 'Food',
                  value: r'$18.50',
                  icon: Icons.restaurant_outlined,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _WelcomeCard(
                  label: 'Privacy',
                  value: 'On device',
                  icon: Icons.lock_outline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: <Widget>[
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(label, style: theme.textTheme.bodySmall),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
