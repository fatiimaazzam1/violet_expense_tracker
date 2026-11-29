# Violet Expense Tracker

Offline personal finance mobile application built with Flutter, Dart and GetX.

## Current status

The app currently runs the Hive expense tracker. Task 2 adds the domain and money foundation and a Drift/SQLite repository layer exercised by standalone tests. Cash onboarding, unified transactions, category management, reports and USD/LBP remain scheduled in [MVP.md](docs/MVP.md). The transition keeps existing Hive files intact.

## Requirements and running the current checkout

- Flutter SDK with Dart `^3.11.3`. See [QA.md](docs/QA.md) for the SDKs used in verification.
- Android toolchain for Android builds and execution.

From the repository root:

```shell
flutter pub get
flutter run
```

On a fresh install, follow the current Welcome flow. The app starts through Hive until the approved SQLite cutover.

## Drift code generation

Phase 2 uses Drift and `drift_dev` 2.32.1, `drift_flutter` 0.3.1 and `build_runner` 2.11.1. The generated Dart files and versioned schema are tracked. After changing the database declarations, regenerate from the project root:

```shell
dart run build_runner build
dart run drift_dev schema dump lib/database/app_database.dart drift_schemas/
```

`build.yaml` limits generation to `lib/database/`. Hive still uses the existing `lib/models/*.g.dart` adapters and runtime dependencies. Future migrations should retain the existing v1 snapshot and export each new schema version.

## Build and validate

```shell
flutter build apk --release
dart format --output=none --set-exit-if-changed .
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test --coverage
git diff --check
```

The formatting, analysis and test commands match the existing GitHub Actions workflow. The APK output path is normally `build/app/outputs/flutter-apk/app-release.apk`. See [QA.md](docs/QA.md) for actual test, build and device evidence.

## Project documentation

- [PRD](docs/PRD.md): approved Task 2 requirements and scope.
- [DECISIONS](docs/DECISIONS.md): active engineering decisions and rationale.
- [ARCHITECTURE](docs/ARCHITECTURE.md): target technical design and actual implementation as it evolves.
- [DESIGN](docs/DESIGN.md): target interactions and visual evidence limitations.
- [MVP](docs/MVP.md): implementation roadmap and progress.
- [QA](docs/QA.md): test plan and actual results.
- [REVIEW](docs/REVIEW.md): findings and delivery readiness.
- [POC](docs/POC.md): optional technical experiment evidence, not implementation instructions.
- [AGENTS](AGENTS.md): coding-agent workflow and authority.

Prior committed versions remain available in Git history. The active documents define Task 2. Bank accounts/transfers, scheduled transactions, multi-currency accounting, automated rates, category icon/type editing and other deferred functionality remain outside the approved scope; see PRD §9. A financial Cash account is not a login account.

## Delivery

Task 2 delivery verification is pending. Update actual functionality, setup, genuine screenshots and verified artifacts as implementation progresses; do not present planned work or historical test results as delivered features.
