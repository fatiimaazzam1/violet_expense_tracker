import 'package:flutter/material.dart';

class StartupView extends StatelessWidget {
  const StartupView({
    required this.errorMessage,
    required this.onRetry,
    super.key,
  });

  final String? errorMessage;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final message = errorMessage;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: message == null
                ? const CircularProgressIndicator(
                    semanticsLabel: 'Opening Violet Expense Tracker',
                  )
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(message, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
