# Violet Expense Tracker — Task 2 Quality Assurance

**Scope:** PRD v2.0.0, ADR-017–ADR-032, C-01–C-08.
**Status:** Phases 1 and 2 are verified locally and in GitHub Actions. Phase 3 local evidence is recorded below. The FR-38 Cash Balance Card has focused local verification. The 2026-12-25 full local regression run passed after repairing widget-test category dependency bindings. Phase 3 CI, owner review and Task 2 delivery verification are pending.

## 1. Authority and evidence

[PRD.md](PRD.md) defines acceptance; [DECISIONS.md](DECISIONS.md) defines approved behavior; [ARCHITECTURE.md](ARCHITECTURE.md) and [DESIGN.md](DESIGN.md) specify the target; [MVP.md](MVP.md) defines milestone gates. This file specifies verification, not new product requirements. Earlier results are available in the committed history; they are not evidence for Task 2. Adapt applicable regression tests and replace assertions for superseded behavior; do not weaken required coverage.

## 2. Test strategy (ADR-032)

| Layer | Approach |
| --- | --- |
| Unit | Exact money parsing/formatting, formulas, date and category rules, controllers with fake repository contracts; simulated failures. |
| Database | Real isolated Drift/SQLite database; in-memory for focused tests and temporary file-backed storage for reopen/persistence tests. Exercise constraints, aggregates, streams, atomic writes and idempotent initialization. |
| Widget | Native forms, targeted reactive state, navigation, dialogs, filter states, error recovery, and responsive layout with isolated dependencies. |
| Schema upgrades | Test applicable future SQLite schema upgrades and preservation of real data. No Hive-to-SQLite migration is in scope (C-05). |
| Integration | Select critical full-app journeys with Flutter `integration_test` on Android, using isolated test data during final QA. |
| Manual | Android emulator/device interaction, restart, offline operation, delivery screenshots and performance measurements. |

Regular CI retains formatting, analysis, automated tests and coverage on pushes and pull requests to main/develop. A separate emulator integration-test job is planned only after configuration and verification. Do not claim it already exists. Preserve existing LF and analysis policy (DECISIONS.md). Playwright is not the planned native-mobile test tool.

## 3. Planned acceptance scenarios

The table defines acceptance scenarios and their primary test layers. Section 5 records the portions exercised by each milestone and the checks still pending. Scenario IDs are for traceability.

| Case | Expected behavior | PRD reference | Primary test layer |
| --- | --- | --- | --- |
| QA-01 Money inputs | Parse exact USD cents from text; accept positive transaction values with at most two fractional digits and maximum $999,999,999.99; reject zero, negative, malformed, unsupported and over-precision inputs. Format USD with two digits. | FR-04, FR-28 | Unit, widget, DB |
| QA-02 Opening balance | Welcome prefills $0.00; explicit confirmation; accept zero or positive up to the same limit; reject negative or over-precision input. Opening balance is not a transaction or monthly income. | FR-32, FR-36–FR-38 | Unit, widget, DB |
| QA-03 First-use persistence | Initialize exactly one Cash account and onboarding consistently; retry after failed initialization without duplicates or partial completion. Relaunch does not reset balance. A legacy Hive flag cannot bypass missing SQLite initialization. | FR-29–FR-32, FR-35–FR-37 | DB, widget, integration |
| QA-04 Default categories | Stable expense IDs and required income defaults; repeated initialization does not duplicate or overwrite existing records; protect defaults. | FR-18, FR-20, FR-28 | DB, unit |
| QA-05 Category validation | Trim names, require nonempty names ≤30 characters and icon/type; case-insensitive uniqueness per type across active/inactive records; same name across different types allowed. | FR-19, FR-22, FR-42 | Unit, DB, widget |
| QA-06 Deactivation | Custom category becomes inactive; historical label/icon/ID preserved, balances unchanged; no physical deletion or bulk reassignment. New assignments exclude inactive categories. | FR-19–FR-21 | DB, widget |
| QA-07 Reactivation | Add matching inactive name/type → original record becomes active with original ID/name/icon even when a different icon is supplied; active duplicate rejected. | FR-22, FR-42 | Unit, DB, widget |
| QA-08 Transaction creation | Income or expense references Cash and matching active category, positive cents, type, date and optional note; exactly one record per successful save; reject missing or incompatible required references. | FR-01, FR-04, FR-07, FR-28, FR-36 | Unit, DB, widget |
| QA-09 Date and note | Default today; past/current local dates allowed, future rejected in picker and business validation; optional note ≤200 characters. | FR-05–FR-07 | Unit, widget |
| QA-10 Details/edit/delete | Details-first; prefilled edit preserves ID and account; type change clears old category and requires compatible active choice; confirmed delete removes one record; canceled delete writes nothing. | FR-02–FR-03, FR-33, FR-39 | DB, widget |
| QA-11 Editing transactions with inactive categories | Existing transaction can retain its own inactive category without reactivation; changed category/type requires an active matching category. | FR-02, FR-07, FR-21 | Unit, DB, widget |
| QA-12 First expense at zero | With opening $0 and no income, $50 expense shows soft warning; cancel → no write and $0; confirm → one expense and −$50; later $200 income → $150. Opening remains $0. | FR-37–FR-39 | Unit, DB, widget, integration |
| QA-13 Projected balance | Add/edit/delete preview uses current − old signed effect + new signed effect. Warn only when projected <0 and lower than current; neutral or improving negative balances do not warn. Ordinary deletion confirmation remains required. Confirmed deficit is permitted. | FR-02–FR-03, FR-39, PRD §5.9 | Unit, DB, widget |
| QA-14 Checked arithmetic | Reject unsupported values/overflow without wraparound or invalid persisted state; protect SQL aggregate, projection and conversion calculations. | FR-04, FR-28, FR-37, FR-43, PRD §5.9 | Unit, DB |
| QA-15 Summaries | Lifetime Cash balance = opening + income − expenses; monthly net excludes opening; empty totals are zero. Edits and deletions change totals correctly; local month rollover refreshes summaries. | FR-14, FR-16–FR-17, FR-38 | Unit, DB, widget |
| QA-16 History | Newest first, grouped by local date; correct sign and green/red styling; category label/icon and note/title where applicable. Separate daily income/expense totals use filtered records. | FR-08–FR-09 | DB, widget |
| QA-17 Filters | All/Income/Expense with compatible category selections (including inactive with history) and inclusive date range; combined filters and clearing; distinct first-time and filtered-empty states; Home totals independent. | FR-10–FR-13, FR-17, FR-40 | Unit, DB, widget |
| QA-18 Rate validation | No assumed market rate; require positive exact rate with at most two fractional digits before enabling LBP; reject invalid inputs; USD remains valid if no rate; persist rate updates. | FR-25, FR-27, FR-43 | Unit, DB, widget |
| QA-19 Conversion | USD input always; display-only conversion from authoritative cents using current rate, round whole LBP ties away from zero. $10.50 × 89,500.50 = 939,755.25 → 939,755 LBP; ±$0.01 at rate 50 → ±1 LBP. Rate/currency changes leave financial rows unchanged and update historical equivalents. | FR-25–FR-27, FR-43 | Unit, DB, widget |
| QA-20 Preferences | Light/dark and USD/LBP settings persist; load saved preferences; on failed write preserve prior state and show retryable failure. | FR-23–FR-27, FR-35, FR-43 | DB, widget |
| QA-21 Integrity | Enforce required fields, PK/FK, category/type compatibility, unique category names per type and amount constraints; reject orphaning operations; atomic related writes and idempotent defaults. No independently stored totals. | FR-07, FR-18–FR-22, FR-28, FR-32 | DB |
| QA-22 Error handling | Missing transaction distinct from read failure; appropriate return/retry. Failed writes retain input/state and no false success/navigation; retry applicable. | FR-03, FR-12–FR-13, FR-24, FR-34–FR-35 | Unit, widget, DB |
| QA-23 Reactive lifecycle | Streams emit initial and changed data; summaries, history and categories update after successful writes; scoped subscriptions disposed; no duplicate subscriptions or unnecessary manual refresh; targeted Obx. | FR-17, NFR-06 | Unit, DB, widget |
| QA-24 Navigation | Home, Transactions, Categories, Settings; accessible Add, Details/Edit/Delete; correct screen states and read-only currency display. | FR-33–FR-35, FR-41, FR-26 | Widget, integration |
| QA-25 Charts (last) | Both current-month charts (income/expense comparison and expense-category pie); correct totals, inactive historical categories included where applicable, display currency and empty states; history filters do not alter charts. | FR-14–FR-17 | DB, widget, manual |
| QA-26 Persistence and offline | Fresh SQLite initialization without importing Hive test data or automatically deleting old files; reopen and device restart preserve Task 2 records; no network required. Test future SQLite upgrades when applicable. | FR-28–FR-32 | DB, integration, manual |
| QA-27 Layout and feedback | English UI, inline validation, target widths 320–430px, light/dark, keyboard/text scaling and long values; no clipping in verified scenarios. | NFR-03–NFR-05, DESIGN.md | Widget, manual |
| QA-28 Performance | Measure startup under 3s and save + UI under 500ms on a documented mid-range Android device; record environment, timing boundary and observations. No claim from library choice or widget tests. Preserve PRD's 10-second expense-entry target as a target, not a result. | NFR-01–NFR-02, PRD §3 | Manual/performance |
| QA-29 Delivery | Full applicable checks; green CI on delivery commit on develop; Android execution; at least three genuine screenshots and requested artifacts verified; record gaps and actual device/platform results. | NFR-07, PRD §8 | CI, integration, manual |
| QA-30 Active custom category rename | Rename an active custom category and verify persistence across restart. Reject default/inactive targets, empty or over-length trimmed names, and case-insensitive duplicates belonging to another active or inactive category of the same type. Allow the same name in a different type. Preserve the category ID, type, icon and active status, linked transaction records and references, amounts, financial classifications and balances. Verify updated labels in history, Details, category filters and reports as those views become available. Failed rename retains the previous valid category state and the entered name for retry. | FR-22, FR-35, FR-44 | Unit, DB, widget |
| QA-31 Home Cash balance card | Load Cash and lifetime totals through repositories; derive balance with the shared formula and exact Decimal values; show loading, missing-account and retryable repository-failure states. The one-time read does not imply continuous synchronization. | FR-38, ADR-028–ADR-030 | Unit, widget |

## 4. Execution and evidence collection

Run focused checks while implementing each phase; run broader regressions when behavior or shared layers change. Inspect the current checkout for exact commands and compatible toolchain. Regular CI uses `flutter pub get` followed by these checks from the repository root:

```shell
dart format --output=none --set-exit-if-changed .
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test --coverage
```

Use `git diff --check` for diff hygiene. Run required Drift code generation when the schema changes using the approved dependency setup. Run `flutter test integration_test -d <android-device-id>` once configured and record its results separately from unit and widget runs. Build the release APK when required and verify Android execution separately.

Final manual/integration priorities: first launch with $0 and first expense cancellation/confirmation, CRUD and type change with balance verification, category renaming, deactivation and reactivation, filters and independent summaries, currency/rate changes and restart, both charts, offline use and recovery. Use isolated test data. Confirm Android device/emulator availability and record its identity and relevant environment before making claims. Physical-device performance targets require suitable hardware, not emulator timing alone.

For each feature, record actual date/commit when available, environment, command, pass/fail/skipped result, test counts if reported, evidence reference and remaining gaps. Include failures and reruns; do not overwrite unrelated historical evidence or fabricate results. Update MVP.md status and REVIEW.md findings when relevant. CI after push is evidence only when its result is observed.

## 5. Task 2 verification record

| Check | Status | Evidence |
| --- | --- | --- |
| Focused and regression tests | Passed locally for Phases 1 and 2 | 24 focused Phase 1 tests, 24 focused Phase 2 tests, and 138 full-suite tests after the final audit corrections |
| Drift/SQLite tests | Passed locally for Phase 2 | 24 focused schema, initialization, repository and binding tests after the final audit corrections |
| Static analysis / formatting | Passed locally for Phases 1 and 2 | Phase 2 reported no analyzer issues and checked 95 files with zero changes. |
| CI | Phases 1 and 2 passed. Phase 3 pending. | [Phase 1 run 46222405312](https://github.com/fatiimaazzam1/violet_expense_tracker/actions/runs/46222405312), [Phase 2 run 46303180819](https://github.com/fatiimaazzam1/violet_expense_tracker/actions/runs/46303180819) |
| Android integration / manual checks | Not run | None recorded |
| Performance | Not measured | None recorded |
| Release artifact / screenshots | Not verified | None recorded |

### Initial Phase 1 evidence — 2026-11-28

Windows x64, Flutter 3.41.5, Dart 3.11.3. Checks ran on the uncommitted Phase 1 working tree based on `e8d1448` on `develop`.

| Command | Actual result |
| --- | --- |
| `flutter test --no-pub --reporter expanded` with the three original Phase 1 test paths | Passed, 24 tests. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 63 files checked and zero changes. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `flutter test --coverage` | Passed, 114 tests, including the 24 Phase 1 tests. Coverage written to `coverage/lcov.info`. |
| `git diff --check` | Passed. |

Initial formatting attempts were blocked by SDK tooling. The restricted Dart process could not write its analytics configuration under AppData. A later attempt, launched alongside focused Flutter tests, failed while the SDK wrapper updated `engine.realm`. Running with normal SDK cache access and sequencing the SDK commands resolved both issues.

- `usd_amount_test.dart` covers the unit portions of QA-01, QA-02, and QA-14. Cases include the approved decimal forms, the zero-opening distinction, the cap and one cent above it, malformed or over-precision inputs, oversized strings, and signed formatting at the integer limits.
- `domain_models_test.dart` covers constructor validation and the domain representation for QA-02, QA-08, QA-09, QA-11, QA-18, QA-20, and QA-30. The category fixtures verify that a label can differ while the same linked identity and attributes are represented. Category operations and their enforcement are later tests.
- `financial_effects_test.dart` covers the pure calculation portions of QA-12 through QA-15. It checks add, edit and delete projections, both sides of the warning rule, opening balance versus monthly net, both arithmetic range failures, and valid results reached through wide intermediates.

The full suite exercised the existing Hive runtime paths. Linked rename behavior, date and note validation at save, confirmation and persistence, and USD/LBP conversion require their respective phases. See the separate GitHub Actions evidence below. Android checks, performance, and delivery remain pending.

### Phase 1 domain folder verification — 2026-11-28

Reran the checks on Windows x64 with Flutter 3.41.5 and Dart 3.11.3 after moving business code into `lib/domain/` and its tests into `test/domain/`. The ten files matched their pre-move contents apart from import lines. The original paths were absent, and a search found no obsolete imports or documentation references.

| Command | Actual result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/domain` | Passed, 24 tests. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 63 files checked and zero changes. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `flutter test --coverage` | Passed, 114 tests. `coverage/lcov.info` contains records under the new domain paths. |
| `git diff --check` | Passed. The relocated files also passed a separate LF and whitespace check. |

### Phase 1 GitHub Actions evidence — 2026-11-29

[Flutter CI run 46222405312](https://github.com/fatiimaazzam1/violet_expense_tracker/actions/runs/46222405312) checked out `f4ba89ad7dc8ba1943ca86caac48ebcb62376ed8` on `develop`, using the Ubuntu runner with stable Flutter 3.50.1. Dependency retrieval, formatting (63 files, zero changes), analysis under the inherited flags, and coverage tests (114 passed) all completed successfully. Analysis reported 24 legacy Flutter Material import deprecation infos.

### Phase 2 local evidence — 2026-11-29

Windows x64 with Flutter 3.41.5 and Dart 3.11.3. The lockfile resolved Drift and `drift_dev` 2.32.1, `drift_flutter` 0.3.1, `build_runner` 2.11.1, SQLite bindings `sqlite3` 3.5.2, `analyzer` 10.0.1, `build` 4.0.7, and `source_gen` 4.2.4. The native query-plan run reported SQLite 3.53.4.

| Command or check | Actual result |
| --- | --- |
| `flutter pub get` | Resolved the approved package versions with the existing SDK and without overrides. |
| `dart run build_runner build` and `dart run drift_dev schema dump lib/database/app_database.dart drift_schemas/` | Restored generated files from their declarations and reproduced the three Dart files and v1 JSON by SHA-256. Both Hive adapter files matched the baseline after scoped generation. |
| `flutter test --no-pub --reporter expanded test/database test/repositories test/bindings/drift_repository_binding_test.dart` | Passed, 20 tests. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 95 files checked with zero changes. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed, no issues after the fixes below. |
| `flutter test --coverage` | Passed, 134 tests, including the existing Phase 1 and Hive regressions. Coverage written to `coverage/lcov.info`. |
| `git diff --check` and LF/whitespace check of new files | Passed. |
| `EXPLAIN QUERY PLAN` on the actual lifetime SQL and normalized-name lookup | On 20,000 Cash movements after `ANALYZE`, SQLite found Cash through its primary key and scanned `transactions` with and without the candidate account/date/ID index. The name lookup used the unique `(type, name_key)` index. No optional transaction index was added. This was a query-plan comparison, without a performance target measurement. |

- `schema_test.dart` covers v1, amount bounds and storage types, composite category/type integrity, inactive historical references, normalized uniqueness, malformed dates including expressions that return NULL, and Settings and note constraints (QA-02, QA-05, QA-08, QA-09, QA-18, QA-21).
- `initialization_test.dart` covers stable defaults, repeatable seeding, rollback and retry, and reopening a temporary database with saved records and foreign keys enabled (QA-04, QA-21, QA-26).
- `drift_repositories_test.dart` covers domain mapping, exact rate storage, and the distinction between absent records, invalid stored data and database read failures (QA-20, QA-22).
- `cash_lifetime_totals_test.dart` covers absent and empty Cash, exact mixed totals and distinct SQL failures. Both directions reach the signed 64-bit maximum and report overflow through the same production query on a background executor. An isolated temporary table supplies the synthetic limit values while the real v1 table keeps its constraints (QA-14, QA-15, QA-22).
- `drift_repository_binding_test.dart` covers shared registration, initialization failure, resource closure and retry (QA-21, QA-22).

Initial code generation removed the legacy adapters when the combining builder still included Hive paths. The two files were restored from the baseline and both builders were scoped to `lib/database/`. The first focused run found a collation builder method unavailable in the pinned Drift release. The category key now uses SQLite's default BINARY collation. The next run exposed Drift's background-isolate exception wrapper. The repository now inspects its typed SQLite cause and distinguishes aggregate overflow from unrelated failures. The first full analysis flagged an experimental import and constructor forwarding. The implementation now imports the exception through Drift's isolate API and uses a super parameter for executor injection.

The GitHub Actions workflow was unchanged. See the final audit and CI result below. Android runtime checks, complete app cutover, transaction mutation checks and reporting verification remain in their scheduled phases.

### Phase 2 final audit verification

Four repository regressions exercise persisted format, argument and range failures, original cause and stack retention, invalid lookup input and propagation of unexpected mapper errors (QA-22). The invalid amount and enum fixtures bypassed check constraints only on their isolated test connection and restored enforcement before reading. The Phase 2 schema and Hive app files matched their prior implementation.

| Command or check | Actual result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/database test/repositories test/bindings/drift_repository_binding_test.dart` | Passed, 24 tests. |
| `dart format --output=none --set-exit-if-changed .` | The first check found a stray leading space in the Drift binding. After correction, the check passed with 95 files and zero changes. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `flutter test --coverage` | Passed, 138 tests, including the existing Hive startup and persistence regressions. Coverage written to `coverage/lcov.info`. |
| `git diff --check` and LF/whitespace checks of changed and new files | Passed. |

The owner reviewed and verified Phase 2 at `65cc340f539ee863fe9e181cdde19d07e9e26603` on `develop`. The Ubuntu/stable Flutter job passed dependency resolution, formatting, analysis under the existing nonfatal info/warning policy, and `flutter test --coverage` with 138 tests passed. CI reported 24 informational `deprecated_member_use` diagnostics for `package:flutter/material.dart` imports. The local Phase 2 analyzer result above was from a different SDK environment. This work leaves the CI policy and Material imports in place. [Phase 2 CI run 46303180819](https://github.com/fatiimaazzam1/violet_expense_tracker/actions/runs/46303180819)

### Phase 3 local evidence — 2026-11-30

Local verification used Windows, Flutter 3.41.5 and Dart 3.11.3.

| Command or check | Actual result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/app_startup_test.dart test/controllers/onboarding_controller_test.dart test/views/mvp_screens_test.dart test/database test/repositories test/bindings` | Passed, 51 tests. |
| `flutter test --coverage --reporter expanded` | Passed, 154 tests, including Hive and Phase 1–2 regressions. Coverage written to `coverage/lcov.info`. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 98 files checked with zero changes. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed with no issues after adding braces to a test fixture. The focused suite passed again after that test-only lint fix. |
| `git diff --check` and LF check on changed and new files | Passed. |

- `cash_onboarding_test.dart` covers exact cents and bounds, overlapping confirmations, file reopen, a missing Settings row on reopen, both Cash/flag mismatches, and a malformed flag. A SQLite trigger forces the flag update to fail after the Cash insert and proves full rollback. A separate trigger simulates a zero-row update. Tests verify retry, preservation of the original balance and preferences, and zero movements (QA-02, QA-03, QA-21, QA-22, QA-26).
- Startup widget tests exercise first use at 320 px even with the Hive flag set, explicit zero confirmation, returning-user routing and the persisted Hive theme. Further cases prove that a failed save retains the exact amount, missing Settings gates both routes, and Hive and SQLite startup failures allow retry without duplicate registration or reopening an already initialized SQLite connection (QA-02, QA-03, QA-22, QA-27).
- The onboarding controller tests exercise invalid input, pending-save protection and retry. The unchanged Phase 1 financial-effect tests still cover the first-expense projection from a zero opening balance. The actual SQLite expense confirmation workflow is scheduled for Phase 5.

The first full run exposed two legacy binding fixtures using the old constructor. Both now provide an initialized in-memory Drift binding and retain their original Hive assertions. Earlier focused attempts also found a missing Drift test extension import and a transient Windows SQLite native-asset copy collision while test processes overlapped. The import was corrected and the checks reran sequentially.

Phase 3 owner review and CI are pending. File-backed SQLite reopening was verified locally. Android process and device restart, visual checks and integrated SQLite transaction behavior remain scheduled checks.

### FR-38 Cash Balance Card local evidence — 2026-12-08

Local verification used Windows, Flutter 3.41.5 and Dart 3.11.3. This is a focused early increment; it does not verify the broader Home/reporting milestone.

| Command or check | Actual result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/controllers/cash_balance_controller_test.dart test/views/home_view_test.dart test/bindings/category_binding_test.dart` | Passed, 15 tests. This covered exact lifetime balance calculation, repository failure and retry, missing Cash, Home card rendering and retry/missing states, and existing Home/binding regressions. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 103 files checked with zero changes. |
| `git diff --check` and `git diff --cached --check` | Passed. |

The first focused test attempt found a missing domain `Transaction` import in the new fake repository test; the import was added and the same focused command then passed. No database or opening-balance data was modified. Full-suite/CI, Android, and continuous-update behavior were not verified or claimed.

### Widget category dependency repair — 2026-12-25

The initial full-suite run passed 167 tests and failed 36 widget tests. Each failure came from a widget-test binding that supplied the account and transaction repositories but not `CategoryRepository`, which `MainBinding` now resolves for `TypedCategoryController` in the shared navigation shell. The 320px layout test's unexpected-exception assertion was a secondary symptom of that missing registration; it was not a separate layout failure.

The bindings now register a shared test fake, and category-management widget assertions target the SQLite-backed typed-category UI contract. The former Hive expectations for adding a category to the legacy expense form and deleting/reassigning linked expenses were replaced with active custom-category creation, default protection and soft deactivation that preserves the category record. This widget coverage uses the fake repository; the Drift/SQLite persistence behavior remains exercised by the database and repository tests. This repair does not complete the Phase 4 acceptance gate or start transaction CRUD.

| Command or check | Actual result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/controllers/typed_category_controller_test.dart test/views/category_management_test.dart` | Passed, 14 tests. |
| `dart format .` | Passed, 111 files checked with zero changes. |
| `flutter analyze --no-fatal-infos --no-fatal-warnings` | Passed, no issues (11.9 seconds on the final run). |
| `flutter test --coverage` | Passed, 203 tests (01:05 on the final run). Coverage written to `coverage/lcov.info`. |
| `git diff --check` | Passed. |

### Phase 5 transaction DAO and repository increment — 2026-12-25

Local Windows checks on `develop` using the installed Flutter SDK and resolved dependencies.

| Command | Result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/database/daos/transaction_dao_test.dart test/repositories/drift_transaction_repository_test.dart` | Passed, 18 isolated SQLite tests. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 113 files checked and zero changes. |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | Passed, no issues after the fake repository updates. |
| `flutter test --no-pub --coverage --reporter expanded` | Passed, 221 tests. Coverage written to `coverage/lcov.info`. |

The initial sandboxed formatter and analyzer stalled at startup. Both checks completed using the installed SDK outside the sandbox. The DAO tests exercise ordered reads, committed stream changes and duplicate protection. Repository cases cover first expense at zero, cancellation by discarding a preview, type changes, retained inactive references, local dates, notes, amount limits, edit and deletion projections, ordinary deletion approval, stale and concurrent confirmations, and failure rollback with retry (QA-10, QA-12 through QA-14 and QA-21, persistence portions).

This evidence covers the DAO and repository increment. Phase 5 controller, dialog, device and CI verification for these changes remain pending.

### Phase 5 GetX transaction controller increment — 2026-12-25

Local Windows checks on `develop` with the installed Flutter SDK and existing dependencies.

| Command | Result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/controllers/transaction_controller_test.dart` | Passed, 14 tests with a controlled fake repository and the GetX binding. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 115 files checked and zero changes. |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `flutter test --no-pub --coverage --reporter expanded` | Passed, 235 tests (01:23). |

The first focused run failed to compile because teardown awaited the synchronous `Get.reset()`. Removing the invalid await fixed teardown. The initial 13 cases passed on rerun. A further case checks retry after the history stream ends unexpectedly. The final focused run includes all 14 cases.

The tests cover a single history subscription, snapshot replacement, independent read and write failures, retry and disposal, add/edit/delete coordination, duplicate submissions, cancellation, renewed approval, stale dialog actions and recovery after failed approval. Repository tests cover the financial and atomic persistence rules. Form, dialog, Android and CI evidence for this increment remains pending.

### Transaction UI increment — 2026-12-26

Local Flutter checks on Windows, branch `develop`, using the existing SDK and dependencies.

| Check | Result |
| --- | --- |
| `dart format --output=none --set-exit-if-changed .` | Passed, 118 files checked and zero changes. |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `flutter test --no-pub --reporter expanded test/views/transactions_view_test.dart test/app_startup_test.dart test/views/mvp_screens_test.dart test/views/home_view_test.dart test/views/expense_form_view_test.dart` | Passed, 44 tests. |
| `flutter test --no-pub --coverage --reporter expanded` | Passed, 245 tests in 01:09, with local coverage in `coverage/lcov.info`. |
| `git diff --check` | Passed. |

Nine focused widget cases exercise the named Add route and history through GetX with fake repositories. They cover loading and retry, both empty states, local-day ordering, filtered totals, signed values, live inactive labels, clearing incompatible assignments, exact USD input, the date ceiling, deactivation, stable draft ID, double submission, back and cancellation, stale actions, renewed approval and failure recovery. A further 320px widget case uses the startup shell with in-memory Drift/SQLite. It checks zero saved rows during the first deficit preview, one Cash expense after approval, watched history and the refreshed Home balance. The legacy Dashboard and expense form retain separate regression coverage through test-only navigation to the chart and the existing expense route.

Early widget runs exposed a GetX named-route result cast and a continuously animating form spinner behind the warning. The caller now reads the dynamically registered result and checks for explicit success. The progress indicator follows repository writes while the form remains locked across approvals. The retry test initially stalled awaiting stream cancellation in the widget test clock. The fake now supplies asynchronous cancellation in the test zone. The first analyzer run also flagged a missing pair of braces on the existing submission guard. The focused rerun and complete suite passed after these corrections.

This increment covers creation and type-filtered history. Details, edit/delete presentation, other filters and live summaries remain planned. Android device, visual fidelity, performance and CI verification for this change remain pending.

### Transactions history, filters and read-only Details — 2026-12-26

Local Flutter checks on Windows on the existing `develop` checkout using the installed SDK and resolved packages.

| Check | Result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/views/transactions_view_test.dart test/repositories/drift_transaction_repository_test.dart test/views/category_management_test.dart` | Passed, 33 cases before the final narrow-layout and swipe cases. |
| `flutter test --no-pub --reporter expanded test/views/transactions_view_test.dart` | Passed, 16 focused history and form widget tests. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 123 files checked and zero changes. |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `flutter test --no-pub --coverage --reporter expanded` | Passed, 253 tests (01:42). |
| `git diff --check` | Passed. |

QA-17 and QA-24 widget cases exercise tab taps and swipes with one live history subscription, type-compatible category choices, inactive historical records, multiple selections, a leap day, open-ended and inclusive ranges, reversed-range feedback, Cancel, Apply and Clear. They check filtered daily totals, tile alignment and signed amounts, Details by ID, disappearance of an open record, and return to the previous filters. A 320px dark-theme widget case uses a long note and the maximum USD amount (QA-27).

QA-09 covers past-month navigation, past-year input, the picker ceiling of today and an invalid future entry. An isolated SQLite repository case verifies that a future update fails, leaves the saved date intact and permits a subsequent past-year correction under the same ID. Existing add and category tests remain in the full suite. The transaction Edit/Delete screens, device runs and CI verification for this increment remain pending.

### Daily header presentation by history tab — 2026-12-26

The focused widget test switches All → Income → Expense → All with mixed records on one day. It checks signed, colored summaries in All, a single neutral amount beside each filtered date, omission of redundant labels and opposite-type zero totals, and the original signs and colors on the individual tiles. Category and multiple-day tests also check the filtered amounts (FR-08, FR-40, QA-17).

| Local check on `develop` | Result |
| --- | --- |
| `flutter test --no-pub --reporter expanded test/views/transactions_view_test.dart test/app_startup_test.dart` | Passed, 24 cases. |
| `flutter test --no-pub --coverage --reporter expanded` | Passed, 254 tests with coverage. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 123 files checked and zero changes. |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `git diff --check` | Passed. |

Device and CI checks for this presentation change remain pending.

### Transaction Edit and Delete UI — 2026-12-26

On `develop`, 53 focused history widget, controller and Drift repository tests passed together. Coverage includes prefilled drafts, retention of an inactive category, type changes, validation, retry, cancellation, renewed approval and filtered history. A separate startup widget test with in-memory SQLite passed. It checked identity preservation, Cash refresh after each committed change, and that the row survived until explicit deletion approval.

| Local check | Result |
| --- | --- |
| `flutter test --no-pub --coverage --reporter expanded` | Passed, 261 tests including the tab-specific daily headers. |
| `dart format --output=none --set-exit-if-changed .` | Passed, 124 files checked and zero changes. |
| `flutter analyze --no-pub --no-fatal-infos --no-fatal-warnings` | Passed, no issues. |
| `git diff --check` | Passed. |

Android and CI checks for this increment remain pending.

### Transaction filter dialog (QA-17) — 2026-12-26

All 23 widget tests in `test/views/transactions_view_test.dart` passed locally. Clear keeps the dialog open with both dates and all category chips cleared. Cancel preserves the applied filters when reopening the dialog. Apply commits the reset on the selected tab. Formatting passed across 124 files and analysis found no issues.
