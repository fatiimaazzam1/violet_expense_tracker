# Engineering Decision Records — Violet Expense Tracker (Task 2)

**Format:** Based on Michael Nygard's ADR standard; includes business decisions.\
**Status:** Owner-approved Task 2 decisions BD-01–BD-09, AD-01–AD-07 and C-01–C-08. Phase 1 is verified locally and in GitHub Actions. Phase 2 passed local checks and its CI is pending. See QA.md for evidence and the register below for implementation status.\
**Companion contract:** [PRD.md](PRD.md), v2.0.0.\
**Historical reference:** Task 1 ADR-001–ADR-016 in the committed Git history; not an implementation contract.

## Authority and scope

This is the active Task 2 decision register. Read it together with the current PRD. It contains the 16 approved Task 2 decisions, the eight approved clarifications and the applicable inherited Task 1 engineering rules. Earlier committed revisions are historical evidence only; their original Accepted statuses do not authorize obsolete behavior. Do not use superseded instructions in Task 2. If current code still uses Hive or expense-only flows, that is the Task 1 baseline, not the target. The implementation fields record progress. Each ADR's verification plan describes intended coverage. QA.md records checks that actually ran.

Sources: original Task 1 ADRs supplied by the owner; original Task 2 requirements PDF (pp. 2–3); earlier Task 2 engineering workflow; owner-reported mentor clarifications; latest owner-approved BD/AD decisions and C-01–C-08. Latest explicitly approved decisions override earlier conflicting proposals. Owner acceptance is not independent confirmation of mentor approval. ADR-017–ADR-032 retain their existing cross-reference identifiers; no new decision is introduced by this separation.

## Inherited Task 1 rules — current applicability

The following table specifies the **active Task 2 treatment** of every original ADR. Retained portions are stated here so that implementing Task 2 does not require consulting earlier revisions. All other Task 1 behavior is historical or superseded as indicated. Retained rules are not new decision records.

| Historical ID | Task 2 disposition | Active Task 2 rule / successor |
| --- | --- | --- |
| ADR-001 | Superseded | Drift + SQLite; repository boundary; fresh database without Hive import of test data (ADR-026, ADR-027, ADR-029; C-05). |
| ADR-002 | Retained | GetX for state management, named routing and dependency injection. Avoid unnecessary competing packages (ADR-029, ADR-030). |
| ADR-003 | Retained and adapted | Use `Get.lazyPut` for route-scoped registrations in Bindings; `Get.put` for app-wide dependencies registered once. Bindings provide constructor dependencies; use one initialized AppDatabase, repository implementations and shared controllers. Keep route-local state scoped and retain shared shell controllers while needed; do not rely on recreating a disposed controller to preserve its state (ADR-029, ADR-030). |
| ADR-004 | Partially superseded | Use Drift streams, GetX Rx variables and targeted `Obx` for reactive state. No mandatory `GetBuilder` or manual `update()` for Task 2. Native Flutter Form/validators handle local input feedback; local widget state can handle ephemeral UI. Business validation still applies before persistence (ADR-030; C-01). |
| ADR-005 | Superseded | Store and calculate integer USD cents; USD/LBP reporting with manual fixed-precision rate, not symbol-only formatting (ADR-018, ADR-023, ADR-024; C-03/C-04). |
| ADR-006 | Superseded | Soft-deactivate custom categories, preserve references, restore original ID/name/icon; no bulk reassignment or physical deletion workflow (ADR-017, ADR-019; C-07). |
| ADR-007 | Superseded for Task 2 | Today/past allowed; future dates rejected (ADR-022). |
| ADR-008 | Retained | Keep `.gitattributes` text normalization to LF, including existing Dart/YAML rules. Do not rerun historical repository-wide normalization unnecessarily. |
| ADR-009 | Retained and extended | Preserve the existing GitHub Actions workflow on push and pull request to `main` and `develop`: dependency retrieval, formatting check, static analysis, tests with coverage. Existing analysis policy (`--no-fatal-infos --no-fatal-warnings`) is inherited unless explicitly revised; record actual results. Add database tests and plan separate emulator integration-test CI after verification (ADR-032). |
| ADR-010 | Retained intent; storage superseded | Welcome on first use, persist completion and initialized Cash together before navigating; failed initialization stays recoverable. Subsequent launches reuse saved account and preferences. Read SQLite state, not a legacy Hive completion flag (ADR-027; C-02/C-05). |
| ADR-011 | Retained and adapted | Transactions → Transaction Details → shared prefilled Edit or confirmed Delete; successful deletion returns to history; balance/history update after success. Apply projected-balance warning when needed (ADR-020, ADR-021, ADR-025). |
| ADR-012 | Retained and adapted | Distinguish missing transaction from storage failure; offer return to Transactions or retry as appropriate. Failed writes preserve input/state; no false success or success navigation. Apply recovery principles to account, category and preference operations (ADR-029, ADR-032). |
| ADR-013 | Retained and adapted | Keep `SettingsController` as the single reactive theme owner (`Rx<ThemeMode>`); load saved theme before the first screen, use `GetMaterialApp` and `Get.changeThemeMode`. Persist via repository/SQLite before applying; on failure retain previous theme and show error. |
| ADR-014 | Superseded | Versioned relational Accounts, Categories, Transactions and Settings; no Hive adapter/box schema in the target (ADR-027). |
| ADR-015 | Retained and extended | Preserve existing default expense category IDs `food`, `transport`, `bills`, `shopping`; seed stable income category identities without duplicates. Use persisted category IDs, not display names or a second UI-only list. Default categories protected (ADR-019, ADR-027). |
| ADR-016 | Partially superseded | Light theme and USD are initial preferences. Persist before applying; failure retains previous setting and supports retry. Initialization must persist before Home. Hive box/key schema, symbol-only currency and partial reassignment recovery are superseded. Use SQLite settings and approved currency/category/onboarding rules (ADR-017, ADR-019, ADR-023, ADR-024, ADR-027, ADR-032). |

**Requirement note:** The original ADR-004 says Task 1's PDF required both `Obx` and `GetBuilder`. C-01 explicitly removes mandatory `GetBuilder` from the owner-approved Task 2 target; it is not a claim of an independently verified change to an external internship rubric. Do not reintroduce mandatory `GetBuilder` based on the historical record.

## Decision index — Task 2 accepted target

| ADR | Approved ID | Title | Decision status | Implementation |
| --- | --- | --- | --- | --- |
| ADR-017 | BD-01 | Soft-delete categories instead of removing referenced records | Accepted by owner | Phase 2 schema preserves inactive links. Deactivation workflow planned. |
| ADR-018 | BD-02 | Represent authoritative money as integer USD cents | Accepted by owner | Phase 1 exact USD cents and limits verified. Phase 2 SQLite cents and integer sums passed local checks. Workflow integration planned. |
| ADR-019 | BD-03 | Define category lifecycle, reactivation and active custom category renaming | Accepted by owner | Phase 2 defaults and typed name uniqueness passed local checks. Category lifecycle operations planned. |
| ADR-020 | BD-04 | Allow transaction type edits while preserving identity | Accepted by owner | Phase 1 typed movement model and signed effect verified. Edit workflow planned. |
| ADR-021 | BD-05 | Validate projected balance with a soft warning | Accepted by owner | Phase 1 projection and warning predicate verified. Phase 2 lifetime read passed local checks. Confirmation and write-time revalidation planned. |
| ADR-022 | BD-06 | Restrict future dates temporarily | Accepted by owner | Phase 2 calendar-date storage passed local checks. Future-date validation at save and in the picker planned. |
| ADR-023 | BD-07 | Persist one user-defined exchange rate | Accepted by owner | Phase 2 exact rate storage and reads passed local checks. Rate entry and updates planned. |
| ADR-024 | BD-08 | Use USD accounting and USD/LBP reporting | Accepted by owner | Phase 1 USD money foundation verified. Phase 2 stores USD cents and typed preferences. LBP conversion and display planned. |
| ADR-025 | BD-09 | Move financial dashboard to Home and schedule reports last | Accepted by owner | Planned. |
| ADR-026 | AD-01 | Choose Drift as SQLite persistence library | Accepted by owner | Phase 2 Drift foundation passed local checks. Phase 2 CI and app cutover pending. |
| ADR-027 | AD-02 | Use a relational schema with database integrity constraints | Accepted by owner | Phase 2 v1 constraints and seed initialization passed local checks. Cash onboarding planned. |
| ADR-028 | AD-03 | Aggregate in SQLite and apply financial formulas in Dart | Accepted by owner | Phase 1 Dart formulas verified. Phase 2 lifetime SQL read passed local checks. Watched summaries and mutation checks planned. |
| ADR-029 | AD-04 | Maintain lightweight repositories and GetX dependency injection | Accepted by owner | Phase 2 repository reads and GetX binding passed local checks. Controller wiring planned. |
| ADR-030 | AD-05 | Use reactive queries selectively with GetX | Accepted by owner | Phase 2 one-time lifetime read implemented. Reactive subscriptions and UI wiring planned. |
| ADR-031 | AD-06 | Use selective indexes and efficient data/UI access | Accepted by owner | Phase 2 query plans evaluated. Later query indexes and device performance measurements pending. |
| ADR-032 | AD-07 | Verify features with layered tests, error handling and CI | Accepted by owner | Phase 1 local checks and CI passed. Phase 2 layered checks passed locally. Phase 2 CI and later integration and device checks pending. |

---

## Accepted Task 2 decisions

## ADR-017: Soft-delete categories instead of removing referenced records (BD-01)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 schema preserves inactive links. Deactivation workflow planned.\
**Product traceability:** PRD FR-20, FR-21.

**Context:** The mentor presented hard deletion with a name snapshot and nullable reference versus deactivation. Task 1 required reassignment.

**Decision:** Use isActive on Category. Deactivate custom categories without deleting them or updating linked transactions. Retain the original foreign key and category record; no mandatory reassignment or name snapshot. See BD-03 for lifecycle details.

**Alternatives considered:** Hard delete + name snapshot retains a name but loses the original relationship and may require updating many transaction rows. Reassign then delete preserves records but alters their historical classifications.

**Rationale:** Preserving identity simplifies joins, filters, future category reports and reactivation. Deactivation is one logical category-row update instead of a bulk transaction rewrite; this is not a measured speed claim.

**Consequences:** Inactive records remain stored, and selection/history queries need different predicates. Historical labels come from the linked category record. See ADR-019 for the approved rename behavior.

**Planned verification:** Deactivation preserves transaction IDs, amounts, category IDs and balances; new transactions cannot use inactive categories.

---

## ADR-018: Represent authoritative money as integer USD cents (BD-02)

**Status:** Accepted by project owner.\
**Implementation:** Phase 1 exact USD cents and limits verified. Phase 2 SQLite cents and integer sums passed local checks. Workflow integration planned.\
**Product traceability:** PRD FR-04, FR-26, FR-28, FR-37.

**Context:** The mentor requires two decimal places and asked for a comparison of exact Decimal and integer minor units. USD is the only input/storage currency.

**Decision:** Use Dart int and SQLite INTEGER for USD cents, including transaction amounts and opening balance. Store positive transaction amounts; type supplies direction. Parse exactly from input, reject invalid or excessive precision, and display USD with two fractional digits. Centralize money operations. C-03: maximum individual USD amount $999,999,999.99 (99,999,999,999 cents); enforce for transactions and opening balance with their respective positive/non-negative rules. Reject excess fractional precision; protect aggregates, projected balances and conversions from overflow.

**Alternatives considered:** Binary double can introduce rounding artifacts. Exact Decimal can be accurate, but Dart typically needs an additional implementation/package and SQLite has no native exact fixed-scale DECIMAL storage.

**Rationale:** Integer cents provide exact addition/subtraction within supported range, native storage and straightforward SUM aggregation. Same-currency Bank/Cash transfers can use exact cents later without a separate decimal package for USD accounting.

**Consequences:** Explicit parsing, formatting and checked arithmetic are necessary. The approved individual limit restricts exceptionally large inputs; aggregate calculations require their own range checks. Exact Decimal is not less accurate than integer cents within the supported scale; integers are simpler for native Dart/SQLite USD storage and SUM. C-04 fixes rate precision and LBP rounding in ADR-023/024; exact storage and checked-arithmetic implementation remain technical work.

**Planned verification:** 10.50 USD becomes 1050 cents; 10 + 20 cents gives 30 cents. Reject zero/negative transaction amounts and more than two fractional USD digits. Test the maximum, above-maximum rejection, excess precision, aggregate/projection/conversion overflow and conversion without floating-point artifacts.

---

## ADR-019: Define inactive category lifecycle and reactivation (BD-03)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 defaults and typed name uniqueness passed local checks. Category lifecycle operations planned.\
**Product traceability:** PRD FR-02, FR-10, FR-18–FR-22, FR-42, FR-44.

**Context:** Soft deletion needs consistent rules for selection, editing, history and adding the same category again.

**Decision:** Keep default categories protected. New assignments require an active category of the matching type. History displays inactive categories and filters include inactive categories with historical transactions. A transaction edit may retain the original inactive category without reactivation. Changing the category assigned to a transaction requires an active compatible category and changes that transaction's reference. Trim names and enforce case-insensitive uniqueness within type across all records. Adding a matching inactive name/type reactivates the original record, preserving its ID, name and icon (C-07); reject active duplicates. A new icon supplied during reactivation does not replace the original. Same name in different types is allowed. Mandatory bulk reassignment is outside scope.

**Owner-approved refinement (planned):** Allow renaming active custom categories. Reject renames of default or inactive categories. Apply the existing trimmed, non-empty, 30-character name limit and case-insensitive uniqueness within the same type against every other active or inactive category. The same name remains allowed across types. Change only the category name, preserving ID, type, icon and active status. Existing transactions keep their category ID, amount and financial classification. Their displayed category name follows the linked record, and balances remain unchanged. Category icon and type editing remain outside scope. ADR-020 continues to govern editing a transaction's amount, type, assigned category, date and note.

**Alternatives considered:** Force reassignment when editing old movements, create a new ID for a deleted name, or physically remove the category. For spelling corrections, requiring deactivation and recreation would leave old transactions linked to the previous name. Name snapshots would require additional stored data and leave historical labels unchanged.

**Rationale:** Preserves classification and stable identity, avoids nullable references and duplicated names, and uses one category-row update for reactivation. Renaming lets users correct naming mistakes in place. The existing relationship supports one category-row update with no new table, snapshot or transaction rewrite.

**Consequences:** Different queries for active selectors and historical filters; normalization and uniqueness need consistent database/application enforcement. History, category filters and reports show the updated linked name after a successful rename. Renaming requires a UI action, repository validation and regression coverage. Physical deletion remains outside scope. Reactivation preserves the original icon.

**Planned verification:** Deactivate Books, edit linked amount without reactivating, reject new assignment, reactivate Books using same ID, name and original icon even if a different icon is supplied; allow Books in a different type. Verify active custom rename success and restart persistence, default/inactive restrictions, empty and over-length names, and conflicts with another active or inactive category of the same type. Verify stable ID/type/icon/status and transaction links, updated history/filter/report labels, unchanged transaction amounts and balances, and recovery that retains the previous valid state after a failed rename.

---

## ADR-020: Allow transaction type edits while preserving identity (BD-04)

**Status:** Accepted by project owner.\
**Implementation:** Phase 1 typed movement model and signed effect verified. Edit workflow planned.\
**Product traceability:** PRD FR-02, FR-03, FR-07, FR-33.

**Context:** Users may mistakenly record income instead of expense. Both share one model.

**Decision:** Edit amount, type, category, date and note on the same transaction record. Preserve ID and Cash account. On type change clear the incompatible category and require an active category of the new type. Generate IDs only on creation; permanently delete an individual transaction after confirmation. Apply BD-05.

**Alternatives considered:** Immutable type requires delete/recreate to correct mistakes; delete/recreate changes identity and adds operations.

**Rationale:** A single record update permits correction without unnecessary writes or duplicate records. Stable IDs and explicit type validation support maintenance.

**Consequences:** Additional validation and tests for type switching and changed financial direction. Future transfers have separately defined editing rules; not implemented now.

**Planned verification:** Edit expense 60 to income 60 on the same ID, choose income category, and verify the balance reflects both reversal and new effect.

---

## ADR-021: Validate projected balance with a soft warning (BD-05)

**Status:** Accepted by project owner.\
**Implementation:** Phase 1 projection and warning predicate verified. Phase 2 lifetime read passed local checks. Confirmation and write-time revalidation planned.\
**Product traceability:** PRD FR-03, FR-38, FR-39; PRD §5.9.

**Context:** The PDF originally blocks expenses above balance. The owner reports mentor clarification allowing negative balances and confirmed saves. The owner approved applying the rule consistently to edits/deletes.

**Decision:** Before add/edit/delete, compute projected = current − old effect + new effect. Income is positive; expense negative. Old effect is zero for create; new effect zero for delete. Show Get.dialog when projected is negative and lower than current balance. Allow cancel or confirm; cancel writes nothing. Ordinary deletion still requires confirmation. After successful persistence derive actual balance from updated records.

**Alternatives considered:** Hard-block deficits; warn only when adding expenses; save first and warn afterward.

**Rationale:** A shared preview formula handles amount/type changes and income deletion without double-counting. In-memory arithmetic introduces no extra write; fresh reads may still be required. Consistent rule is reusable for future account-specific validation.

**Consequences:** Extra scenarios and tests. Exact dialog arrangement is a design detail. Neutral or balance-improving operations do not need a deficit warning even if still negative.

**Planned verification:** Current 40, old expense 60, new expense 150: projected −50. Cancel retains original record and 40; confirm yields −50. First expense with zero balance is allowed after confirmation, without any preceding income. With opening $0, canceling a $50 expense retains $0 and writes nothing; confirming yields −$50, then $200 income yields $150. Opening balance remains $0. See C-02 and ADR-027 for the non-negative opening input rule.

---

## ADR-022: Restrict future dates temporarily (BD-06)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 calendar-date storage passed local checks. Future-date validation at save and in the picker planned.\
**Product traceability:** PRD FR-05.

**Context:** The mentor deferred future-date functionality. Task 1 allowed future expenses with confirmation; the owner approved restricting them for Task 2.

**Decision:** Keep the date field and picker, default to today, allow past and current local calendar dates, disable future-date selection and reject future dates in application validation.

**Alternatives considered:** Retain Task 1 future-date behavior with immediate effects, or implement a scheduled/effective-date policy now.

**Rationale:** Keeps current balance tied to recorded movements, avoids scheduling logic and date-triggered financial updates. Existing date representation supports later extension.

**Consequences:** Users cannot pre-record planned movements. Future effective-date rules and any necessary schema changes remain deferred; do not promise no future migration.

**Planned verification:** Today and past accepted; tomorrow rejected by UI and application validation.

---

## ADR-023: Persist one user-defined exchange rate (BD-07)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 exact rate storage and reads passed local checks. Rate entry and updates planned.\
**Product traceability:** PRD FR-25–FR-27, FR-43.

**Context:** The mentor-approved currency behavior is manual USD-to-LBP reporting conversion, offline.

**Decision:** Default reporting currency to USD; no invented default rate. Accept a valid positive finite rate with at most two fractional digits; represent it exactly using fixed precision (C-04). Persist it and reporting preference locally. Require a valid rate before enabling LBP; otherwise retain USD and request configuration. Allow updates; change display only, not financial records.

**Alternatives considered:** Hardcoded rate, live rate API, or rate snapshots on every transaction.

**Rationale:** Simple offline preferences avoid network calls and repeated transaction updates. Shared rate supports consistent presentation and can be replaced by an approved provider later.

**Consequences:** Users maintain the rate themselves. Historical equivalents use the current rate. Rate scale and precision are approved; exact storage representation and safe numeric bounds/checks for the rate and intermediate conversion operations are implementation details. Reject excess precision rather than silently changing the input. No live Sayrafa integration.

**Planned verification:** Changing illustrative rate from 90,000 to 95,000 changes $10 display from 900,000 to 950,000 LBP, with 1000 cents unchanged; preferences survive restart.

---

## ADR-024: Use USD accounting and USD/LBP reporting (BD-08)

**Status:** Accepted by project owner.\
**Implementation:** Phase 1 USD money foundation verified. Phase 2 stores USD cents and typed preferences. LBP conversion and display planned.\
**Product traceability:** PRD FR-04, FR-25–FR-28, FR-43.

**Context:** The mentor confirmed USD input and LBP balance display; owner approved extending reporting conversion to all read-only financial amounts.

**Decision:** All input (including opening balance and editing) uses USD. Store and calculate in USD cents. Convert read-only amounts (balance, totals, net, history, details, charts when delivered) for selected USD/LBP reporting. Label inputs USD. LBP equivalent = cents / 100 × configured rate, rounded only for display to the nearest whole LBP, with ties away from zero (C-04). Use exact fixed-precision conversion and protect against overflow.

**Alternatives considered:** Mixed native currency entry/accounting, balance-only conversion, or rewriting transaction values on toggle.

**Rationale:** Centralized formatting avoids repeated logic and unnecessary transaction reads/writes; preserves authoritative values and avoids repeated conversion errors. Future same-USD transfers use the same units.

**Consequences:** Historical LBP equivalents change with rate; no historical FX accounting. Fixed rate precision and whole-LBP rounding are approved; display values may differ from a sum of independently rounded lines. Authoritative totals always come from USD cents, not displayed rounded values.

**Planned verification:** Switch currency and rate without changing transaction rows or USD balances; form input remains USD. Verify 1,050 cents at 89,500.50 gives 939,755 LBP displayed; verify positive and negative half-LBP ties round away from zero.

---

## ADR-025: Move financial dashboard to Home and schedule reports last (BD-09)

**Status:** Accepted by project owner.\
**Implementation:** Planned.\
**Product traceability:** PRD FR-08–FR-17, FR-38, FR-40, FR-41.

**Context:** Task 2 requires unified history and financial summaries; mentor clarified reports follow core financial data/statistics.

**Decision:** Navigation: Home, Transactions, Categories, Settings. Home shows current balance and monthly income, expenses and net; keep Add Transaction accessible. Transactions displays all movements newest first grouped by day with type/category/date filters, income green/plus and expense red/minus. Details-first editing/deletion remains. Display separate daily income and expense totals from the records matching active history filters (C-08), not just a net. History filters do not change Home totals or charts. Implement the required income-versus-expense chart and retain the expense-category pie chart, both for the current local calendar month, after core transactions/calculations are verified (C-06).

**Alternatives considered:** Separate Dashboard tab or independent income/expense history screens; build charts before financial functionality.

**Rationale:** Clear screen responsibilities and reusable query results avoid duplicated financial state. Reports can build on tested totals and filters.

**Consequences:** Navigation and existing screens need refactoring. Two charts require more screen space and testing, but answer distinct questions (income versus spending and expense distribution). Separate daily totals add header information but preserve both financial directions. Exact chart presentation remains for the reporting phase; advanced reports deferred.

**Planned verification:** Home summaries correct; Transactions filters operate independently; daily totals match the visible records; both current-month charts verified at final reporting phase.

---

## ADR-026: Choose Drift as SQLite persistence library (AD-01)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 Drift foundation passed local checks. Phase 2 CI and app cutover pending.\
**Product traceability:** PRD FR-28–FR-31.

**Context:** Task 2 replaces Hive with SQLite and needs relational queries, reactive state and future schema evolution.

**Decision:** Use Drift with SQLite, while retaining GetX and repository boundaries. Generated mapping, type-safe query APIs, watch() and migration tooling are the reasons for choosing it.

**Alternatives considered:** sqflite also provides SQL aggregation, constraints and transactions, with simpler setup but more manual mapping/query and refresh management. Hive is the previous storage approach.

**Rationale:** Drift reduces manual mapping and supports development-time checks and migration testing. Efficient SQL and streams support future accounts, transfers and reports. No inherent runtime speed advantage over sqflite is claimed.

**Consequences:** Additional dependencies, generation and learning curve. Verify compatible versions during implementation. C-05: the owner confirms the existing Hive data is development test data, with the mentor-reported exception documented in PRD §11. No Hive-to-SQLite migration or import is required; initialize fresh SQLite without automatically deleting Hive files. Future SQLite schema upgrades must preserve real user data.

**Planned verification:** Build generated database code; verify local/CI compatibility, actual fresh SQLite initialization and persistence before cutover; test future SQLite schema upgrades when applicable, not a Hive import.

---

## ADR-027: Use a relational schema with database integrity constraints (AD-02)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 v1 constraints and seed initialization passed local checks. Cash onboarding planned.\
**Product traceability:** PRD FR-07, FR-18–FR-22, FR-28, FR-36, FR-42.

**Context:** Unified transactions need stable account/category relationships and protection from invalid records.

**Decision:** Use Accounts, Categories, Transactions and Settings. Account and Category each relate one-to-many to Transactions. Required foreign keys, primary keys, NOT NULL, positive integer amount/type checks, normalized name uniqueness within type and category/type compatibility at database and application levels. Enable FK enforcement, restrict accidental referenced deletion; use a composite foreign key for the category ID/type relationship. Seed stable defaults and Cash initialization idempotently; version schema. Opening balance stored on Account; no persisted independent current balance/totals. C-02: prefill $0.00 and require confirmation; accept non-negative opening balance within the individual USD amount limit. C-05: persist account initialization and onboarding completion atomically, using SQLite initialization state rather than assuming a legacy Hive onboarding flag is sufficient.

**Alternatives considered:** Separate income/expense tables; application-only validation; category-name snapshots; independently stored balances; adding transfer tables now.

**Rationale:** Normalized structure preserves relationships, supports SQL joins/aggregation and future accounts. Database guards supplement controller validation.

**Consequences:** Schema constraints and tests add effort. Exact physical columns, normalized-name implementation, key representation and schema version mechanics finalized in database phase. Negative opening input is invalid; current negative balance is allowed after the approved warning. No positive opening balance or preceding income is required for the first expense. No Bank or transfer table now.

**Planned verification:** Reject invalid/missing FK, mismatched type and duplicates; seed once; verify zero/non-negative opening inputs, no duplicate Cash or reset on restart, consistent onboarding after failure, and legacy Hive onboarding does not bypass missing SQLite initialization; preserve historical relationships and restart state.

---

## ADR-028: Aggregate in SQLite and apply financial formulas in Dart (AD-03)

**Status:** Accepted by project owner.\
**Implementation:** Phase 1 Dart formulas verified. Phase 2 lifetime SQL read passed local checks. Watched summaries and mutation checks planned.\
**Product traceability:** PRD FR-14, FR-17, FR-28, FR-38, FR-39; PRD §5.9.

**Context:** Home needs sums and balance without retrieving all transaction rows solely for summaries.

**Decision:** Use SQLite aggregation through Drift, return integer-cent totals via repository contracts; handle empty sums as zero. Dart applies opening + income − expense, monthly net and BD-05 projected balance formula. Current balance includes all recorded Cash movements; monthly figures use current local calendar month, excluding opening from net. Enforce C-03 range protection for aggregate totals and projected balances; an overflow must not produce a wrapped or misleading balance. Opening balance is not income.

**Alternatives considered:** Load all movements and sum in Dart; maintain independently persisted balance/totals.

**Rationale:** Avoid transferring all rows for summary calculations. Centralized business formulas are reusable and independently testable. Derived results avoid separate stored totals becoming inconsistent.

**Consequences:** Dedicated aggregation queries, numeric bounds and correctness tests required. Runtime performance depends on queries and indexes.

**Planned verification:** Opening 100, income 700, expenses 150 => balance 650; monthly net 550 if all movements in month. No movement rows returned just to compute aggregate.

---

## ADR-029: Maintain lightweight repositories and GetX dependency injection (AD-04)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 repository reads and GetX binding passed local checks. Controller wiring planned.\
**Product traceability:** PRD FR-35, NFR-06.

**Context:** Task 1 controllers rely on HiveService. Task 2 needs persistence abstraction and testable application logic.

**Decision:** Controllers depend on repository interfaces, not Drift/SQLite/Hive. Drift implementations use database queries/DAOs and map records to domain models as appropriate. AppDatabase handles connection/schema/migrations. Bindings assemble dependencies; reuse shared controllers and scope form state. Views collect input/display state; keep financial logic in application layer.

**Alternatives considered:** Direct concrete storage service or full Clean Architecture with extra use-case layers.

**Rationale:** Dependency inversion limits storage coupling, enables fake repositories in tests, and keeps query logic separate. Shared initialized connection avoids duplicate database instances.

**Consequences:** More interfaces, mapping and DI configuration. Exact names and controller splits are implementation choices, not additional approved requirements. A storage change can still require a data migration or contract evolution.

**Planned verification:** Controller tests use fake repositories; verify source imports and DI wiring; no duplicate shared state owners.

---

## ADR-030: Use reactive queries selectively with GetX (AD-05)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 one-time lifetime read implemented. Reactive subscriptions and UI wiring planned.\
**Product traceability:** PRD FR-17, NFR-02, NFR-06.

**Context:** Multiple screens must update after database writes without duplicated manual refresh logic.

**Decision:** Use Drift watch() for data that stays synchronized: transaction history, active categories, financial summaries. Use get() for one-time reads, initialization and validation. Repository exposes Stream or Future; controllers subscribe, update observables and dispose subscriptions; Obx observes targeted UI state. C-01: GetBuilder and manual update() are not required for reactive financial data; Flutter Form and validators handle local input feedback, with business validation before saving; local widget state is suitable for temporary UI interactions. Refresh month-dependent queries on month change. Currency changes format existing results; history filters do not affect Home summaries.

**Alternatives considered:** Manual re-read after every successful CRUD; watch all queries.

**Rationale:** Drift observes relevant database changes; GetX observes application state. Reduces coordination code and redundant manual refreshes.

**Consequences:** Watched queries can rerun when relevant tables change even if final result is unchanged. Manage lifetimes and avoid duplicates. C-01 explicitly supersedes the mandatory dual-mechanism policy of historical ADR-004 for Task 2. Inspect existing source before modifying it; no blanket unrelated refactor is required. Neither Obx nor GetBuilder is inherently faster in every case.

**Planned verification:** Successful database mutation updates affected streams/UI; canceled/failed write shows no false success; verify subscription disposal and month rollover.

---

## ADR-031: Use selective indexes and efficient data/UI access (AD-06)

**Status:** Accepted by project owner.\
**Implementation:** Phase 2 query plans evaluated. Later query indexes and device performance measurements pending.\
**Product traceability:** PRD NFR-01, NFR-02, NFR-06.

**Context:** Transaction history and financial summaries may grow; optimize useful access paths rather than adding unmeasured complexity.

**Decision:** Consider date, categoryId, accountId and type indexes according to actual query patterns, including composite alternatives. Verify query usefulness; do not index every column. Use SQL aggregation/filtering, lazy list rendering, targeted Obx, selective subscriptions and one initialized connection. Avoid unnecessary reads/writes and stored summary caches.

**Alternatives considered:** No indexes, index every attribute, load all data, or precompute/cache balances prematurely.

**Rationale:** Indexes can reduce search/sort cost for suitable queries; lazy UI reduces widget work; SQL aggregation reduces application memory pressure. Supports future reporting and account filters.

**Consequences:** Indexes consume storage and add write maintenance; a low-selectivity type index may not help alone. Exact index set and measured performance remain implementation work. Preserve PRD startup <3s and save/update <500ms targets; no claims until measured.

**Planned verification:** Inspect query plans for representative queries and verify performance targets with actual measurements; do not use test pass as performance evidence.

---

## ADR-032: Verify features with layered tests, error handling and CI (AD-07)

**Status:** Accepted by project owner.\
**Implementation:** Phase 1 local checks and CI passed. Phase 2 layered checks passed locally. Phase 2 CI and later integration and device checks pending.\
**Product traceability:** PRD FR-35, NFR-07; PRD §8.

**Context:** Task 1 has existing tests and green CI reported by owner. New financial rules and persistence need regression protection.

**Decision:** Adapt relevant Task 1 tests; unit tests with fake repositories, real Drift/SQLite tests for CRUD/constraints/aggregation/atomicity, widget tests, migration tests for applicable future schema upgrades, and selective Flutter integration_test journeys during final QA. Preserve existing CI formatting, analysis, tests and coverage. Plan a dedicated emulator job only after configuring and verifying it. Translate persistence failures to application outcomes, distinguish missing data, preserve input/state and report no false success.

**Alternatives considered:** Manual tests only; integration-only testing; Playwright for native mobile (not chosen); mandatory emulator job before verification.

**Rationale:** Fast focused tests protect correctness during changes; end-to-end tests verify UI-to-database behavior; migration testing reduces upgrade risk. Atomic operations apply all related writes or none. Separate heavier integration work keeps routine CI focused.

**Consequences:** Additional test code, setup and execution time. Exact test cases, package versions, emulator configuration and evidence recorded as implemented. No new test counts or device verification claimed.

**Planned verification:** Run focused and full checks as appropriate; test failure/cancellation, persistence, warnings, type changes, category lifecycle and currency. Verify actual Android/device and CI results before delivery.

---

## Earlier workflow reconciliation, final clarifications and implementation gates

The earlier workflow used D01–D18 as design proposal identifiers. The mapping below is not an assertion that every earlier proposal was accepted. The updated PRD and accepted successor ADRs define the target.

| Earlier workflow | Task 2 disposition / reference |
| --- | --- |
| D01 Minimal Account | One default Cash entity and reference; FR-36, ADR-027. Bank deferred. |
| D02 Opening balance lifecycle | First launch, prefill $0.00, explicit confirmation, non-negative within limit, persist once; FR-32/37, C-02. No history income entry. |
| D03 Opening correction | Not required; deferred under PRD §9. |
| D04 Derived balance | ADR-028. No stored current balance. |
| D05 Positive amounts / negative balance | ADR-018/021. Warning confirms rather than blocks. |
| D06 Effective date | ADR-022 supersedes future-date proposal. |
| D07 Unified transaction | FR-01/28, ADR-020/027. |
| D08 Editing/deletion | ADR-020/021. Type edits allowed; same ID. |
| D09 Typed categories | ADR-019/027. |
| D10 Protect referenced categories | ADR-017/019 replace bulk reassignment with soft deletion. |
| D11 Single base currency | ADR-018/024. |
| D12 Exchange rate | ADR-023; manual rate, no automatic source. |
| D13 Integer money | ADR-018. |
| D14 SQLite constraints | ADR-027/031. |
| D15 Repositories | ADR-029. |
| D16 Home/reactivity | ADR-025/030. Charts last. |
| D17 Bank/transfers | Deferred; no transfer schema selected. |
| D18 No Hive test-data migration | Owner-confirmed development test-data exception; no Hive migration; fresh SQLite; no automatic deletion. PRD FR-30 and §11, C-05. |

### Final owner-approved clarifications

These supplement the accepted ADRs without allocating new ADR numbers. Their implementation progress is recorded under the related ADRs and verified against QA.md.

| ID | Accepted clarification | Related ADRs |
| --- | --- | --- |
| C-01 | Drift + GetX observables + targeted Obx; no mandatory GetBuilder | ADR-030; inherited-rule table (ADR-004) |
| C-02 | Prefilled $0.00 opening balance; explicit confirmation; non-negative input; negative current balance allowed | ADR-021, ADR-027 |
| C-03 | Maximum individual USD amount $999,999,999.99; two fractional digits; checked aggregates/projections/conversions | ADR-018, ADR-028 |
| C-04 | Positive exact fixed-precision manual rate with up to two fractional digits; whole-LBP display, ties away from zero | ADR-023, ADR-024 |
| C-05 | No Hive migration for existing test data; fresh SQLite; consistent first-use initialization; safe future SQLite upgrades | ADR-026, ADR-027 |
| C-06 | Retain expense-category pie chart and add income-versus-expense comparison, both current month, both last | ADR-025 |
| C-07 | Reactivate original category ID, name and icon | ADR-019 |
| C-08 | Separate daily income and expense totals from filtered transactions | ADR-025 |

### Implementation gates (technical details, not reopened decisions)

| Item | Handling |
| --- | --- |
| Existing data | No Hive import or automatic deletion. Fresh SQLite initialization is approved; future real data protected through versioned upgrades. |
| Numeric implementation | Implement approved limits and rounding exactly; review rate storage representation, safe intermediate arithmetic and overflow handling before coding affected behavior. No invented market rate. |
| Query/index and schema implementation | Confirm precise Drift package versions, physical schema, constraints, query plans and index selection during database work. Logical schema is approved. |
| Reporting | Both current-month charts are required and scheduled last; precise visual presentation remains an implementation detail. |
| CI and verification | The Android emulator job remains planned. QA.md records phase-specific Task 2 tests and CI evidence. Task 1 results remain historical. |

## How to add or revise a decision

1. Assign the next ADR number and add a summary row. Preserve previous decision history; explicitly link successors. Use Git history for prior revisions; do not treat superseded behavior as active.
2. Use Context → Decision → Rationale → Consequences, with alternatives, product traceability and verification where applicable.
3. Distinguish proposed from accepted decisions and planned from implemented behavior. Do not silently change a business or architectural decision.
4. Obtain owner approval before changing the contract. Update affected companion documents and tests when applicable.
5. Commit only when explicitly authorized; use the existing Git conventions. The historical suggested message is `docs: add ADR-XXX <title>`.

**Decision status values:** Proposed, Accepted, Deprecated, Superseded. Historical Task 1 statuses refer only to Task 1; current applicability is defined in this register. Implementation status requires evidence.

**Review gate:** Review this document alongside PRD v2.0.0 and the other companion documents before the Codex read-only comprehension and repository consistency check. No source, tests, dependencies or Git state are changed by this document.
