import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'bindings/app_binding.dart';
import 'bindings/drift_repository_binding.dart';
import 'controllers/settings_controller.dart';
import 'repositories/errors/repository_exception.dart';
import 'routes/app_pages.dart';
import 'routes/app_routes.dart';
import 'services/hive_service.dart';

import 'views/startup_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Give Flutter the root widget so it can start building the widget tree.
  runApp(VioletExpenseTrackerApp(hiveService: HiveService()));
}

// Describes the app's root widget.
class VioletExpenseTrackerApp extends StatefulWidget {
  // Injects storage dependencies.
  const VioletExpenseTrackerApp({
    required this.hiveService,
    // Pass the initialization function itself so startup can call it later.
    this.initializeDrift = DriftRepositoryBinding.initialize,
    // Flutter uses the widget's type and key to determine
    // whether it can reuse the existing State.
    super.key,
  });

  final HiveService hiveService;
  final Future<DriftRepositoryBinding> Function() initializeDrift;

  // Creates the State object that manages changing state and lifecycle callbacks.
  @override
  State<VioletExpenseTrackerApp> createState() =>
      _VioletExpenseTrackerAppState();
}

// Manages application startup state and determines
// the initial route after storage initialization.
class _VioletExpenseTrackerAppState extends State<VioletExpenseTrackerApp> {
  late final _settingsController = SettingsController(widget.hiveService);
  DriftRepositoryBinding? _driftBinding;
  late Future<void> _startupAttempt;
  String? _initialRoute; // Can change during startup.
  // setState tells Flutter to schedule a rebuild when this value changes.
  String? _startupError;

  @override
  void initState() {
    super.initState();
    // Store the Future<void> for cleanup. Flutter calls initState once per State.
    // Start initializing storage and loading saved preferences.
    _startupAttempt = _start();
  }

  Future<void> _start() async {
    try {
      await widget.hiveService.initialize();
      if (!mounted) return; // Stop startup if the State has been removed.
      if (!await _settingsController.loadSettings()) {
        _showError('Could not load your saved preferences. Please retry.');
        return;
      }
    } catch (_) {
      _showError(
        'Could not open your saved expenses and preferences. Please retry.',
      );
      return;
    }

    // Check whether this State is still mounted in the widget tree.
    // Stop execution if Flutter disposed of the State
    // while waiting for the asynchronous operation.
    if (!mounted) return;
    try {
      // Call the binding initializer if needed.
      // `??=` initializes and stores the binding only when _driftBinding is null.
      final binding = _driftBinding ??= await widget.initializeDrift();
      if (!mounted) return;
      final cash = await binding.accountRepository.readInitializedCash();
      if (!mounted) return;
      setState(() {
        _initialRoute = cash == null ? AppRoutes.welcome : AppRoutes.home;
      });
    } on RepositoryException catch (error) {
      _showError(
        error.kind == RepositoryFailureKind.invalidData
            ? 'Saved Cash setup is incomplete or inconsistent. Please retry.'
            : 'Could not read your Cash setup. Please retry.',
      );
    } catch (_) {
      _showError('Could not open your Cash database. Please retry.');
    }
  }

  void _showError(String message) {
    if (mounted) {
      setState(() => _startupError = message);
    }
  }

  // Retry clears the startup error so the startup screen shows loading again.
  void _retry() {
    if (_startupError == null) return;
    setState(() => _startupError = null);
    _startupAttempt = _start();
  }

  @override
  void dispose() {
    // Performs cleanup when the application's root State is removed.
    // After startup finishes, close the database if one was initialized.
    unawaited(
      _startupAttempt.whenComplete(
        // Closing the database is an asynchronous operation.
        () => _driftBinding?.database.close(),
      ),
    );
    // dispose returns without waiting for startup or database closure.
    super.dispose();
  }

  // Each build describes the current UI. It displays the startup screen
  // until storage is ready and the first route has been chosen.
  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      useMaterial3: true,
    );
    final initialRoute = _initialRoute;
    if (initialRoute == null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Expense Tracker',
        theme: theme,
        home: StartupView(errorMessage: _startupError, onRetry: _retry),
      );
    }
    // Then build returns the main GetX application.
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Expense Tracker',
      // GetX uses initialBinding to register app-wide dependencies at startup.
      initialBinding: AppBinding(
        widget.hiveService,
        _settingsController,
        // Pass the existing binding. `!` asserts it is non-null at this point.
        _driftBinding!,
      ),
      // initialRoute selects the first named route.
      initialRoute: initialRoute,
      theme: theme,
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: _settingsController.themeMode.value,
      // getPages supplies the route definitions. When GetX opens Home,
      // it calls MainBinding to register that route's controllers.
      // Ordinary UI rebuilds do not re-register controllers.
      getPages: AppPages.routes,
    );
  }
}
