# Violet Expense Tracker

Offline personal finance mobile application built with Flutter, Dart and GetX.

## Current status

The existing implementation is the expense tracker using Hive. The approved Task 2 target extends it to an Income & Cash Tracker with Drift/SQLite, unified income/expense transactions, a Cash opening balance, typed categories with active custom category renaming, Home financial summaries and USD/LBP reporting. These are planned target capabilities, not claims that the current checkout implements them. See [MVP.md](docs/MVP.md) for current progress. No Hive test-data migration is required; do not automatically delete existing Hive files.

## Requirements and running the current checkout

- Flutter SDK compatible with the actual Dart constraint in `pubspec.yaml` (previously `^3.11.3`; verify against the checkout).
- Android toolchain for Android builds and execution.

From the repository root:

```shell
flutter pub get
flutter run
```

On a fresh install, follow the Welcome flow. Storage and startup behavior follow the current implementation until the approved Task 2 cutover is complete. Update setup instructions when dependencies or required code generation change.

## Build and validate

```shell
flutter build apk --release
dart format --output=none --set-exit-if-changed .
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test --coverage
git diff --check
```

The formatting, analysis and test commands match the existing GitHub Actions workflow. The formatting check does not rewrite files. Check actual results in [QA.md](docs/QA.md). The APK output path is normally `build/app/outputs/flutter-apk/app-release.apk`; verify the actual artifact and device execution before claiming delivery. No Task 2 build, test, screenshots or device result is asserted here.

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
