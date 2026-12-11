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
  runApp(VioletExpenseTrackerApp(hiveService: HiveService()));
}

class VioletExpenseTrackerApp extends StatefulWidget {
  // Injects storage dependencies to support testability.
  const VioletExpenseTrackerApp({
    required this.hiveService,
    this.initializeDrift = DriftRepositoryBinding.initialize,
    super.key,
  });

  final HiveService hiveService;
  final Future<DriftRepositoryBinding> Function() initializeDrift;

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
  String? _initialRoute; //can change during startup
  String?
  _startupError; //setstate tells flutter rebuild based on theses changes

  @override
  void initState() {
    super.initState();
    _startupAttempt =
        _start(); //initial storage and existing preferences loading
  }

  Future<void> _start() async {
    try {
      await widget.hiveService.initialize();
      if (!mounted) return; //stop start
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

    if (!mounted) return;
    try {
      //call binding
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

  //Loading and error screens with Retry
  void _retry() {
    if (_startupError == null) return;
    setState(() => _startupError = null);
    _startupAttempt = _start();
  }

  @override
  void dispose() {
    //Performs cleanup when the application's root State is removed.
    unawaited(
      _startupAttempt.whenComplete(
        () => _driftBinding?.database.close(), //close connnection
      ), //db.close asynchronous opration
    ); //wait statrup operation till finishing then afer that close the database
    super.dispose(); //dispose doesnt wait for these 2 operations to finish
  }

  @override
  //Displays the startup screen until storage is ready,
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      useMaterial3: true,
    );
    final initialRoute = _initialRoute;
    if (initialRoute == null) {
      return MaterialApp(
        title: 'Violet Expense Tracker',
        theme: theme,
        home: StartupView(errorMessage: _startupError, onRetry: _retry),
      );
    }
    //then launches the main GetX application.
    return GetMaterialApp(
      title: 'Violet Expense Tracker',
      initialBinding: AppBinding(
        widget.hiveService,
        _settingsController,
        _driftBinding!,
      ),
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
      getPages: AppPages.routes,
    );
  }
}
