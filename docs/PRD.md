# Product Requirements Document — Violet Expense Tracker

**Version:** 2.0.0 (proposed document revision)\
**Author:** Fatima Azzam (Intern)

## Baseline and authority

This document defines the **target Task 2 product contract**, not the current implementation. The app runtime still uses the existing Flutter/GetX/Hive implementation. Phase 1 is verified locally and in GitHub Actions. Phase 2's standalone Drift foundation passed local checks and its CI is pending. See `MVP.md` and `QA.md` for Task 2 status and verification evidence. Task 1 verification remains historical. Preserve the Task 1 PRD v1.1.0 and its history in Git.

Sources: original Task 1 PRD v1.1.0; VioletPro *Flutter Income & Cash Tracker — Intern Task 2* (`IncomesRequirements.pdf`, pp. 2–3); *Task 2 engineering workflow* (earlier design proposal); subsequent owner-reported mentor clarifications; owner-approved business and architectural decisions (BD-01–BD-09, AD-01–AD-07) and final clarifications C-01–C-08. Latest explicitly approved decisions override conflicting earlier proposals. A mentor clarification reported by the owner is not proof of formal mentor approval of this entire document. See [DECISIONS.md](DECISIONS.md) for active Task 2 decision reasoning, including applicable inherited rules, and `ARCHITECTURE.md` for technical implementation. Prior revisions are historical references in Git, not active instructions. Those documents must be aligned with this revision before implementation begins.

Existing FR-01–FR-35 and NFR-01–NFR-07 identifiers are retained for traceability; their Task 2 meanings are defined below. New functional requirements start at FR-36. Do not interpret a preserved ID as a claim that its revised behavior is implemented.

## 1. Product Overview

**Violet Expense Tracker** is a personal finance mobile application that enables users to record, categorize and review incomes and expenses, track a Cash balance, and review monthly financial summaries. It operates fully offline and stores data on the device. Task 2 targets Flutter/Dart, GetX, Drift and SQLite. There is no backend, user authentication, cloud sync or runtime network requirement. A financial Cash account is a local entity, not a user login account. The app targets Android and iOS; Android is the internship's device-verification platform.

## 2. Problem Statement

Users need a simple way to understand not only where their money goes but also how much they receive and their current recorded balance. A single offline application should manage income and expenses, preserve historical classifications, and reflect corrections accurately without requiring a subscription or network connection. Currency reporting should be understandable without introducing multi-currency accounting.

## 3. Objectives

1. Retain the Task 1 target of recording an expense in under 10 seconds; extend the shared workflow to incomes.
2. Provide a clear daily view of financial movements with type, category and date-range filters.
3. Display the current Cash balance and current-calendar-month income, expenses and net on Home.
4. Provide the required income-versus-expense comparison chart and retain the Task 1 expense-category chart, both for the current calendar month, after core financial functionality is verified.
5. Operate reliably without internet connectivity and retain saved data across app/device restarts.
6. Support accurate fixed-precision USD accounting and consistent USD/LBP reporting using a user-defined rate.
7. Establish a maintainable local data model that can later support Bank accounts and transfers without implementing them now.

## 4. Target Users

- **Primary:** Individuals tracking personal finances on their phone without a subscription or login.
- **Secondary:** Students and young professionals who need a lightweight personal finance tracker.
- **Technical context:** Users with basic smartphone literacy; the UI must be intuitive without a tutorial.

## 5. Functional Requirements

All requirements in this section are Must unless explicitly marked otherwise. Chart implementation is scheduled last but remains required for Task 2. Optional and deferred features are identified separately.

### 5.1 Unified Transaction Management

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-01 | Add an income or expense using a shared transaction workflow with type, USD amount, matching category, date and optional note. Each transaction references the default Cash account. Every saved movement is one transaction; do not create a duplicate history record. | Must |
| FR-02 | Edit an existing transaction from Details with prefilled values. Amount, type, category, date and note are editable; preserve its original ID and Cash account. Changing type clears the incompatible category and requires an active category matching the new type. | Must |
| FR-03 | Permanently delete a transaction from Details after confirmation, applying FR-39 when necessary. On success return to the appropriate transaction history, show success feedback, and update history and summaries. Failed deletion must not report success. | Must |
| FR-04 | Transaction amounts must be positive, valid USD values representable exactly in integer cents. Reject zero, negative, malformed, non-finite, unsupported-range and over-precision inputs; accept no more than two fractional USD digits and a maximum individual amount of $999,999,999.99 (99,999,999,999 cents). Reject overflow rather than silently rounding, wrapping or truncating authoritative amounts. Type, not the sign of the stored amount, determines direction. Display USD amounts to exactly two decimal places. | Must |
| FR-05 | Default the transaction date to today and retain a date picker. Allow past and current local calendar dates only. Prevent future-date selection and reject future dates through application validation; planned/scheduled transaction behavior is deferred. | Must |
| FR-06 | The note is optional and limited to 200 characters. | Must |
| FR-07 | Reject saving a transaction with an invalid amount, missing category, missing account, invalid date, or incompatible type/category relationship. Existing inactive-category retention is allowed only as defined in FR-21. | Must |

### 5.2 Transaction History

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-08 | The Transactions screen displays all saved income and expense movements grouped by local calendar day (e.g., Today, Yesterday or a date). Display income with a plus sign and green styling, and expense with a minus sign and red styling. Retain category label/icon, date, amount and note/title where applicable, and separate daily income and expense totals calculated from transactions matching the active history filters. | Must |
| FR-09 | Sort transactions newest first by transaction date. | Must |
| FR-10 | Filter transaction history by one or more categories. Include inactive categories with historical transactions; category filters must respect the selected transaction type. | Must |
| FR-11 | Filter transactions by an inclusive start/end date range. | Must |
| FR-12 | Display a distinct filtered-empty state when no transactions match the current filters. | Must |
| FR-13 | Display a distinct first-time empty state when no transactions exist, with a hint to add the first transaction. Retain loading and retryable error states where applicable. | Must |
| FR-40 | Support an All / Income / Expense type filter. Combine it with category and date-range filters without altering stored records or Home financial totals. A unified filtered list satisfies the PDF's income history and expense history requirements. | Must |

### 5.3 Home Dashboard and Reporting

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-14 | Home displays current-calendar-month total income, total expenses and net, in the selected reporting currency. Current-month calculations use the local calendar month. Monthly net equals monthly income minus monthly expenses and excludes the opening balance. | Must |
| FR-15 | Display the required income-versus-expense comparison chart and retain the existing expense-category pie chart, both for the current local calendar month. Implement both after core transactions and financial calculations are verified. Exact chart presentation remains a reporting-phase design detail. | Must — reporting phase |
| FR-16 | Show an appropriate empty state for charts when no applicable transactions exist; display valid zero-valued financial summaries rather than treating empty aggregation results as errors. | Must |
| FR-17 | Home summaries and transaction history update after successful add, edit or delete. Financial summaries must use current data and the current calendar month, including after month changes. Changing history filters must not change Home totals. | Must |
| FR-38 | Display the current Cash balance prominently at the top of Home, including the opening balance and all recorded financial movements. Negative balances are permitted. | Must |
| FR-41 | Bottom navigation is Home, Transactions, Categories and Settings. Integrate Dashboard into Home; replace the separate Dashboard tab with Transactions. Keep an accessible Add Transaction action and Details-first editing/deletion. | Must |

### 5.4 Categories

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-18 | Retain default expense categories Food, Transport, Bills, Shopping. Add default income categories Salary, Freelance, Sales, Gift, Other. Each category has an Income or Expense type. Defaults are seeded idempotently with stable identities. | Must |
| FR-19 | Create custom categories with a name, icon and transaction type. Display and manage income and expense categories separately. New transaction category selection shows only active categories matching the transaction type. | Must |
| FR-20 | Deactivate custom categories rather than physically deleting them. Default categories cannot be deleted/deactivated. Deactivation must not alter transaction records or balances. | Must |
| FR-21 | Preserve historical category ID, label/icon access and relationships when a category is inactive. Inactive categories are excluded from new assignments, but an existing transaction may retain its original inactive category without reactivating it when edited. Changing category requires an active category of the matching type. Remove mandatory bulk reassignment on category deletion. | Must |
| FR-22 | Require a non-empty trimmed category name limited to 30 characters. Enforce case-insensitive uniqueness within the same type across both active and inactive categories. Same names in different types are allowed. | Must |
| FR-42 | Adding a category whose normalized name and type match an inactive category reactivates the existing record and preserves its original ID, name and icon; a newly supplied icon does not replace the existing icon. An active duplicate is rejected. | Must |
| FR-44 | Allow renaming of active custom categories only. Apply FR-22 name validation and reject names used by any other category of the same type, including inactive categories. Preserve ID, type, icon and active status. Update the category record so linked transactions display its updated name through the existing relationship. Preserve linked transaction records, category IDs, amounts, financial classifications and balances. Category icon and type editing remain deferred. | Must |

### 5.5 Settings and Reporting Currency

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-23 | Toggle between light mode and dark mode. | Must |
| FR-24 | Persist theme preferences across restarts. A failed preference write retains the previous valid preference and reports a retryable error. | Must |
| FR-25 | Select USD or LBP as the reporting currency. USD is the default. USD remains the only financial input and storage currency. EUR and GBP are no longer Task 2 reporting options. | Must |
| FR-26 | Apply reporting currency consistently to read-only financial amounts (balance, income, expenses, net, transaction history/details and charts when delivered). USD amounts are formatted with two decimals. LBP equivalents use the current user-configured USD-to-LBP rate, rounded to the nearest whole LBP with ties rounded away from zero. Convert from the authoritative USD amount, not from previously rounded display values. Clearly label Add/Edit and opening balance inputs as USD, regardless of reporting currency. | Must |
| FR-27 | Persist reporting currency across restarts; switching currency changes only presentation, not stored transaction amounts or authoritative USD calculations. | Must |
| FR-43 | Allow the user to manually configure and update a valid positive finite USD-to-LBP exchange rate in Settings, with up to two fractional digits, using an exact fixed-precision representation. Reject invalid or over-precision values; protect conversion calculations from overflow. Persist the rate locally. No default market rate is assumed; if none is valid, request configuration before enabling LBP and retain USD display. Updating the rate refreshes LBP presentation without rewriting financial records. Historical LBP equivalents use the current rate, not historical exchange rates. | Must |

### 5.6 Local Storage and Data Integrity

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-28 | Store accounts, categories, transactions and settings locally in SQLite via Drift. Authoritative monetary amounts (including opening balance) are integer USD cents. Persist valid required relationships and stable identities. Do not store independent current balances or income/expense totals. | Must |
| FR-29 | Preserve saved data and initialized Cash balance after closing and reopening the app. | Must |
| FR-30 | Preserve saved data after device restart and protect real user data during future SQLite schema upgrades. The original Task 2 PDF requires Task 1 expense preservation; for this project the owner confirmed that existing Hive records are development test data and no Hive-to-SQLite migration is required (C-05; see Section 11). Initialize a fresh SQLite database. No destructive reset or deletion of existing Hive data is authorized by this document. | Must |
| FR-31 | All core features operate fully offline. No network requests, exchange-rate APIs or external accounting services are required. | Must |

### 5.7 Onboarding, Transaction Details and Error Handling

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-32 | Retain the first-launch Welcome flow, integrate Cash initialization, and persist onboarding completion and the initialized account before entering the main application. Persist Cash initialization and onboarding completion consistently (all related writes succeed or fail together). Subsequent launches use the existing initialized SQLite account and skip completed onboarding; do not create duplicates or reset opening balances. A previous Hive onboarding flag must not bypass missing SQLite Cash initialization. No login or backend is introduced. | Must |
| FR-33 | Selecting a movement in Transactions opens Transaction Details with its type, amount in selected display currency, category, date, optional note and Edit/Delete actions. | Must |
| FR-34 | If a requested transaction no longer exists, show an explicit not-found state with a path back to Transactions, distinct from a persistence failure. | Must |
| FR-35 | Report read and persistence failures explicitly and provide an appropriate retry path. Failed saves/deletes preserve current input and state; do not report success or navigate as though the operation succeeded. Apply equivalent recovery principles to category, account and preference operations. | Must |

### 5.8 Cash Account, Opening Balance and Soft Warnings

| ID | Requirement | Priority |
| :--- | :--- | :--- |
| FR-36 | Provide one default financial Cash account. All Task 2 movements reference that account. No Bank accounts, account transfers or account management UI are required. | Must |
| FR-37 | On first use, prefill the starting USD opening balance with $0.00 and require explicit confirmation. Accept zero or positive USD values only, up to $999,999,999.99, with no more than two fractional digits. Persist it once; it is not income and is not a normal history transaction or part of monthly net. Do not reset it on relaunch or currency changes. No opening balance correction/adjustment feature is required. | Must |
| FR-39 | Before add/edit/delete, determine the projected current balance. Show a soft warning using `Get.dialog` if the operation creates or worsens a negative balance. Allow cancellation or explicit confirmation to continue, including the first expense when the balance is zero. Cancellation writes nothing. A confirmed negative balance is valid and must not be blocked solely for being negative. No previous income or positive opening balance is required to record the first expense. Ordinary deletion still requires confirmation. | Must |

### 5.9 Financial rules and examples (normative behavior)

- Income contributes `+amountCents`; expense contributes `-amountCents`. Stored transaction amounts remain positive.
- Current balance = opening balance + lifetime recorded income − lifetime recorded expenses for the Cash account.
- Monthly net = income in the current calendar month − expenses in the current calendar month. Opening balance is excluded; transaction history filters do not change either calculation.
- Before a write, projected balance = current balance − old financial effect + new financial effect. For creation the old effect is zero; for deletion the new effect is zero. The preview does not persist changes or create extra transactions. After successful persistence, derive the actual result from the updated records.
- A deficit warning is required when projected balance is negative **and** lower than the current balance. Neutral or balance-improving edits do not require a deficit warning, even if the resulting balance is still negative. If deletion also requires confirmation, communicate the consequences clearly; the exact dialog arrangement is an implementation detail.
- LBP reporting = USD equivalent × manually configured LBP-per-USD rate. Accept a positive rate with at most two fractional digits and represent it exactly using fixed precision. Round the final display amount to the nearest whole LBP, with ties away from zero. Convert only for display; all authoritative sums and balance formulas remain in USD cents. No mixed-currency accounting or historical FX snapshots.
- Enforce the individual USD amount limit and protect aggregate totals, projected balances and conversion calculations from overflow. Do not silently round authoritative inputs or persist an invalid financial operation. The implementation of checked arithmetic and exact rate storage is technical work, not a change to these rules.
- Daily income and expense totals are separate, computed from the visible filtered transactions; they are not a single daily net. Home summaries and charts are independent of history filters.

| Example | Expected result |
| :--- | :--- |
| Opening $0; add $50 expense | Warn; cancel keeps $0; confirm yields −$50. |
| Opening $100; add $60 expense | Balance $40. |
| Edit that $60 expense into $60 income | Balance $160; same ID and a compatible income category. |
| Add $80 expense after the previous edit | Balance $80. |
| Opening $100; record $700 income and $150 expense in the same month | Balance $650; monthly net $550. |
| $10.50 USD at illustrative rate 90,000 LBP/USD | 1,050 cents stored; 945,000 LBP displayed; stored value unchanged on rate changes. |
| Deactivate a category with transactions | Category ID and historical movements remain unchanged; no balance change. |
| Opening $0; confirm $50 expense; later add $200 income | Current balance changes from $0 to −$50 to $150. Opening balance remains $0. |
| $10.50 USD at illustrative rate 89,500.50 LBP/USD | Exact equivalent 939,755.25 LBP; display 939,755 LBP. |
| +$0.01 and −$0.01 at illustrative rate 50 LBP/USD | Exact equivalents +0.5 and −0.5 LBP; display +1 and −1 LBP. |

## 6. Non-Functional Requirements

The existing Task 1 targets remain targets, not claims of measured Task 2 performance.

| ID | Requirement |
| :--- | :--- |
| NFR-01 | Launch in under 3 seconds on a mid-range Android device. |
| NFR-02 | Adding a transaction completes (save + UI update) in under 500ms. Verify after implementation; proposed measurement boundary is from final save confirmation to UI update, excluding user decision time. |
| NFR-03 | Responsive, usable layouts for screen widths of 320–430px. |
| NFR-04 | All user-facing text is in English. |
| NFR-05 | Clear inline field validation messages. |
| NFR-06 | Retain GetX controllers, bindings, routes and reactive state. Use GetX observables and targeted Obx for reactive UI; GetBuilder and manual update() are not required for the Task 2 target (C-01). Local widget state is suitable for ephemeral UI interactions. Controllers depend on repository contracts, not storage-specific APIs. |
| NFR-07 | Maintain a working GitHub Actions pipeline on pushes to develop (and retain existing main/develop coverage): formatting check, static analysis, automated tests and coverage. Heavier device integration tests are planned separately after emulator configuration is verified. |

Technical constraints from accepted AD-01–AD-07: versioned Drift/SQLite schema and relational constraints; SQL aggregation of stored values, Dart business formulas; repository contracts and dependency injection; selective `watch()` streams and `get()` one-time reads; targeted `Obx` rebuilds without requiring `GetBuilder`; query-driven indexes, lazy list rendering and one initialized database connection; explicit failures and layered tests. See `DECISIONS.md` and `ARCHITECTURE.md` for design details. Do not assume a library choice alone guarantees performance or data integrity.

## 7. User Flows

**Flow 1 — First launch:** Welcome → confirm prefilled $0.00 or enter a valid non-negative opening USD amount → persist account and onboarding completion together → Home. On later launches load the existing state; a failed initialization is retryable and must not create duplicate accounts.

**Flow 2 — Add income/expense:** Add Transaction → choose type → enter USD amount → select active matching category → optional date/note → Save → validate → evaluate projected balance → warning/confirmation when required → persist one transaction → success feedback and updated Home/Transactions. Cancel or failed persistence must not create a record.

**Flow 3 — Edit:** Transactions → select transaction → Details → Edit → prefilled form → change fields/type → require compatible category if type changes → evaluate projected balance → confirm if needed → update same ID → refresh financial state.

**Flow 4 — Delete:** Transactions → Details → Delete → confirmation (include deficit warning if applicable) → delete on confirmation → success and updated history/summaries. Failure remains recoverable from Details.

**Flow 5 — Filter history:** Transactions → select type, category and/or inclusive date range → apply → show grouped matching records or filtered-empty state. Home totals remain unchanged.

**Flow 6 — Categories:** Categories → choose Income/Expense → add a custom category, rename an active custom category or deactivate a custom category → preserve historical relationships. Adding a matching inactive category restores the same record with its original ID, name and icon. Active duplicates are rejected.

**Flow 7 — Theme and reporting currency:** Settings → change theme or select USD/LBP → if LBP requires a rate, configure it → persist valid preferences → display updated values; storage remains USD cents.

**Flow 8 — Review financial summary:** Home → current Cash balance and monthly income, expenses, net → both current-month charts after reporting phase implementation.

## 8. Acceptance Criteria (Summary)

Task 2 is ready for acceptance when:

1. All Must requirements in Section 5 are implemented and verified, including both current-month charts in the final reporting phase.
2. Applicable inherited Task 1 functionality remains working; behavior explicitly superseded by Task 2 is tested against the new requirements.
3. All NFRs are satisfied. Report any outstanding verification gaps for owner/mentor review; an unverified target is not a passed criterion. Do not claim startup or save-time targets without measurement.
4. Unit tests cover cents parsing/formatting, financial formulas, warnings and controller logic using fake repositories; real Drift/SQLite tests cover persistence, constraints, aggregation and atomic operations; widget tests cover forms, dialogs, filtering and reactive state. Migration tests cover applicable future SQLite schema upgrades; no Hive import tests are required. Include the zero-opening-balance first expense (cancel and confirm), amount boundaries and overflow, exact rate/rounding, filtered daily totals, category reactivation preserving original icon, and atomic first-use initialization. Verify category renaming against FR-44, including validation, linked labels, restart persistence and failure recovery.
5. Critical end-to-end journeys are exercised using Flutter `integration_test` and manual Android verification during final QA, using isolated test data. A dedicated emulator CI job is planned after configuration and verification; regular CI is not blocked on an unverified job.
6. GitHub Actions CI is green on `develop` for the delivery commit. Report actual command results, not historical counts as Task 2 evidence.
7. The app runs on an Android emulator/device without crashes in the tested scenarios; README includes setup steps and at least three genuine screenshots (retained Task 1 delivery criterion), and requested delivery artifacts are verified before claiming readiness.

See `QA.md` for detailed planned tests and actual evidence, and `REVIEW.md` for the readiness assessment.

## 9. MVP Scope

**In scope:** All Must Task 2 requirements, the NFRs, acceptance criteria and approved architecture. Core operations are completed before charts and reports. The app remains single-user, offline and Cash-only.

**Deferred / outside current scope:**

- Bank accounts, transfers and additional account-management functionality.
- Future-dated/planned transactions and their financial behavior.
- Advanced reports beyond the income-versus-expense comparison and retained expense-category chart.
- Opening balance correction/adjustment system, dedicated debt model and transaction audit/version history.
- Native LBP entry, multi-currency accounts, historical exchange rates and automated rate providers (including Sayrafa).
- Category icon editing, category type editing, permanent category deletion and mandatory bulk reassignment.
- CSV/PDF export, monthly budgets, notifications, multilingual support, cloud sync or login accounts (retained exclusions).

Do not implement deferred features without explicit approval.

## 10. Constraints

- **Technology:** Flutter/Dart, GetX, Drift/SQLite; no backend or network dependency. Exact compatible package versions are selected during implementation.
- **Platforms:** Android and iOS targets; Android is the internship's device testing target. Retain existing supported-platform constraints pending dependency compatibility checks.
- **Team:** Single developer (intern); the owner approves scope, architecture and implementation milestones.
- **Delivery:** Task 2 presentation deadline communicated by the owner is Tuesday, December 1, 2026. This is a planning constraint, not a delivery guarantee.
- **Historical Task 1 constraints:** two-week internship window and evaluation rubric (code quality 25%, GetX 25%, UI/UX 20%, features 20%, delivery 10%) were recorded in v1.1.0. They are not independently reconfirmed for Task 2.

## 11. Assumptions, approved deviations and implementation details

- Retain the offline single-device model and Task 1 assumption that uninstall may remove data (no export in scope). The original baseline assumed Android 8.0+, iOS 13+ and at least 50 MB free storage; actual package/platform requirements and storage needs must be verified, not guaranteed by these assumptions.
- **Existing data (C-05):** The original PDF requires Task 1 expenses to appear as Cash Out without data loss. The owner reports the mentor's test-data exception (earlier workflow D18) and has explicitly confirmed that the existing Hive data is development test data. No Hive-to-SQLite migration is required or in scope. Start with a fresh SQLite database; do not automatically erase the old Hive files. Any destructive cleanup is outside the approved work. Future SQLite schema upgrades must preserve real user data. The exception applies to this project's existing test data, not to future real user data.
- **Opening balance (C-02):** Prefill $0.00, require confirmation, accept non-negative input within the individual amount limit, persist once. A negative current balance after a confirmed expense is allowed; a negative opening input is not. No opening balance correction workflow is required.
- **Money and exchange rate (C-03, C-04):** Maximum individual USD amount $999,999,999.99; no more than two fractional USD digits. Protect aggregates, projections and conversions from overflow. Positive manual LBP-per-USD rate, at most two fractional digits, exact fixed-precision representation. LBP display rounds to whole pounds, ties away from zero; authoritative cents never change. Exact rate storage and checked-arithmetic implementation must respect these rules.
- **Reactive state (C-01):** Use Drift streams, GetX observables and Obx; GetBuilder is not mandatory for Task 2. Historical Task 1 ADR-004 remains available in the committed Task 1 history; its mandatory dual-mechanism policy is superseded for the owner-approved Task 2 target, not claimed as a new mentor waiver.
- **Reporting (C-06):** Retain the expense-category pie chart and add the required income-versus-expense comparison chart, both for the current month. Implement both last. Exact visual design remains a feature-level detail.
- **Category restoration (C-07) and daily totals (C-08):** Restore the original category ID, name and icon; display separate daily income and expense totals for filtered history. Neither operation changes the authoritative financial records or Home totals.
- **Implementation details:** final query/index choices, class names, dependency versions, UI text and emulator CI configuration are feature-level technical work subject to review. They must respect approved behavior and cannot be used to change scope silently.

## 12. Resolved Decisions and Supersession

These references use the owner's approved BD/AD identifiers. Historical ADR-001–ADR-016 belong to the committed Task 1 history, for reference only. [DECISIONS.md](DECISIONS.md) contains the active Task 2 decisions and the inherited-rule/supersession mapping. This PRD does not allocate new ADR numbers.

| Task 1 resolved decision | Task 2 disposition | Reference |
| :--- | :--- | :--- |
| RD-01 — Symbol-only currency (ADR-005) | Superseded: actual USD/LBP display conversion with a manual rate; USD storage/calculation only. | BD-02, BD-07, BD-08 |
| RD-02 — Block deletion and require reassignment (ADR-006) | Superseded: soft deletion, history preservation and reactivation. | BD-01, BD-03 |
| RD-03 — Allow future dates with warning (ADR-007) | Superseded for Task 2: allow today/past only. | BD-06 |
| RD-04 — Welcome completion in Hive (ADR-010) | Retain first-launch intent; integrate persistent Cash initialization and SQLite. | AD-01, AD-02; FR-32, FR-37 |
| RD-05 — Details before editing/deleting (ADR-011) | Retain Details-first intent; generalize to unified transactions. | BD-04, BD-09 |
| RD-06 — Explicit missing/persistence failures (ADR-012) | Retain behavior, replace storage-specific coupling. | AD-04, AD-07 |

| Approved ID | Decision | Requirement references |
| :--- | :--- | :--- |
| BD-01 | Category soft deletion | FR-20, FR-21 |
| BD-02 | Integer minor units | FR-04, FR-26, FR-28, FR-37 |
| BD-03 | Category lifecycle, reactivation and active custom category renaming (owner-approved refinement) | FR-10, FR-18–FR-22, FR-42, FR-44 |
| BD-04 | Edit transaction type while preserving identity | FR-02, FR-03, FR-07 |
| BD-05 | Projected balance soft warning | FR-03, FR-38, FR-39; §5.9 |
| BD-06 | Today/past date policy | FR-05 |
| BD-07 | Manual exchange rate | FR-25–FR-27, FR-43 |
| BD-08 | USD accounting, USD/LBP reporting | FR-04, FR-25–FR-28, FR-43 |
| BD-09 | Home dashboard, Transactions navigation, reports last | FR-08–FR-17, FR-38, FR-40, FR-41 |
| AD-01 | Drift and SQLite | FR-28–FR-31 |
| AD-02 | Relational schema and data integrity | FR-07, FR-18–FR-22, FR-28, FR-36, FR-42 |
| AD-03 | SQL aggregation and Dart financial formulas | FR-14, FR-17, FR-28, FR-38, FR-39; §5.9 |
| AD-04 | Repository and GetX architecture | FR-35, NFR-06 |
| AD-05 | Reactive streams, one-time reads and GetX | FR-17, NFR-02, NFR-06 |
| AD-06 | Selective indexes and efficient queries | NFR-01, NFR-02, NFR-06 |
| AD-07 | Testing, error handling and CI | FR-35, NFR-07; §8 |

### Final clarification traceability

All eight clarifications are accepted by the project owner and supplement the existing BD/AD decisions; they are not new ADR numbers. See `DECISIONS.md` and `QA.md` for the implementation status and verification evidence.

| ID | Approved clarification | Requirement / decision reference |
| :--- | :--- | :--- |
| C-01 | Drift streams + GetX observables + Obx; no mandatory GetBuilder | NFR-06; AD-05 / ADR-030; historical ADR-004 disposition |
| C-02 | Confirm prefilled zero or enter non-negative opening balance; negative current balance allowed | FR-32, FR-37, FR-39; BD-05 / ADR-021; AD-02 / ADR-027 |
| C-03 | Individual USD limit, two decimal digits, checked arithmetic | FR-04, FR-37, §5.9; BD-02 / ADR-018; AD-03 / ADR-028 |
| C-04 | Exact positive manual rate, two fractional digits maximum; whole-LBP rounding ties away from zero | FR-26, FR-43; BD-07/08 / ADR-023/024 |
| C-05 | No Hive migration of development test data; fresh SQLite, consistent initialization, future safe upgrades | FR-28–FR-32, §11; AD-01/02 / ADR-026/027 |
| C-06 | Both current-month charts, implemented last | FR-15/16; BD-09 / ADR-025 |
| C-07 | Reactivate with original ID, name and icon | FR-42; BD-03 / ADR-019 |
| C-08 | Separate daily income and expense totals from filtered history | FR-08, FR-40; BD-09 / ADR-025 |

## 13. Traceability

### Original Task 2 PDF (pp. 2–3)

| PDF requirement | Task 2 PRD reference / disposition |
| :--- | :--- |
| Offline personal tracker; one cash balance; every movement recorded | FR-01, FR-28–FR-31, FR-36–FR-38 |
| Income default/custom categories; type separation | FR-18–FR-22, FR-42 |
| Income CRUD with amount/category/date/note | FR-01–FR-07, FR-33–FR-35 |
| Income history grouped by day; category/date filters | FR-08–FR-13, FR-40 |
| Opening balance on first launch, zero permitted | FR-32, FR-36, FR-37 |
| Income adds and expense subtracts; balance on dashboard | FR-38, §5.9 |
| Warning and block if expense exceeds balance | **Modified by reported mentor clarification:** warn and allow confirmation; FR-39, BD-05 |
| Dashboard cash balance, monthly income/expenses/net | FR-14, FR-17, FR-38, FR-41 |
| Income-versus-expense chart | FR-15, FR-16; required, scheduled last alongside the retained expense-category chart |
| Existing Task 1 expenses counted as Cash Out with no data loss | FR-30, §11; owner-confirmed development test-data exception; no Hive migration, no automatic deletion |
| Unified transactions; edit/delete recalculates balance | FR-01–FR-03, FR-17, FR-28, FR-39; §5.9 |
| Newest first, daily groups, green income/red expenses; type/category/date filters | FR-08–FR-13, FR-40 |

### Retained Task 1 requirements

| Task 1 capability | Task 2 reference |
| :--- | :--- |
| Expense CRUD, field limits, validation | FR-01–FR-07 (generalized) |
| Grouped history, sorting, filters and empty/loading states | FR-08–FR-13, FR-40 |
| Monthly dashboard and chart behavior | FR-14–FR-17 (expanded; retain expense-category chart per C-06) |
| Default/custom categories and name validation | FR-18–FR-22, FR-42 (deletion policy superseded) |
| Theme and currency preferences | FR-23–FR-27, FR-43 (currency behavior superseded) |
| Offline storage and persistence | FR-28–FR-31 (storage superseded) |
| Welcome, Details, missing-record and persistence errors | FR-32–FR-35 (adapted) |
| Responsive UI, GetX and CI | NFR-01–NFR-07 |

---

**Review gate:** Owner reviews this revision, aligns the companion decision, architecture, design, MVP, QA, README and agent documents, and verifies the complete documentation against the actual repository before authorizing implementation. This document records the approved target; it contains no new implementation or verification claim.
