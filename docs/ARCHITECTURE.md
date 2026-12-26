# Violet Expense Tracker — Architecture and Implementation

**Scope:** Task 2 — offline Income & Cash Tracker (Flutter/Dart, Android and iOS).\
**Status:** Phases 1 and 2 are verified. Phase 3 uses SQLite for Cash onboarding. The main shell exposes unified SQLite history and transaction CRUD. Home retains its earlier Hive expense list and a one-time SQLite Cash read. See QA.md for verification evidence.\
**Authority:** [PRD.md](PRD.md) v2.0.0 and [DECISIONS.md](DECISIONS.md) (ADR-017–032, applicable inherited rules, C-01–C-08). [DESIGN.md](DESIGN.md) defines presentation; [QA.md](QA.md) records verification. Companion documents must be aligned before implementation.

This document describes how the approved contract is to be realized. It does not introduce new product or architectural decisions. The current Task 1 implementation still uses Flutter, GetX and Hive; preserve its architecture record in Git history. Earlier committed revisions are historical only. When inspecting the repository, distinguish actual implementation from the target below. Report a conflict with the PRD or active decisions rather than silently changing them.

## 1. Architecture principles and baseline

- Keep Flutter/Dart and GetX for state, routing and dependency injection. Keep all core functionality offline; no backend, login, network exchange-rate service or cloud sync.
- Use Drift with SQLite, a single initialized database connection and lightweight repository contracts. Do not introduce a competing state-management framework or unnecessary Clean Architecture layers.
- Keep UI/input feedback, business rules, data access and storage separate. Preserve reusable widgets and existing Material 3 violet theme.
- Store exact USD cents, derive balances and totals, and use database constraints as well as application validation. Do not treat the choice of SQLite or Drift alone as evidence of integrity or performance.
- Apply reactive queries only where continuing updates are needed. Use GetX observables and targeted `Obx`; `GetBuilder` is not mandatory for Task 2.
- Implement within the approved scope; Bank accounts, transfers, scheduled transactions, opening-balance correction and advanced reports remain deferred.

Startup loads the legacy theme and preferences, then reads the SQLite Cash setup state to choose Welcome or Home. The rest of the runtime follows the staged cutover in MVP.md.

## 2. Layers, responsibilities and dependency direction

```mermaid
flowchart TD
    V[Views and widgets] --> C[GetX controllers / application rules]
    C --> R[Repository contracts]
    C --> M[Domain models and money rules]
    I[Drift repository implementations] -. implements .-> R
    I --> D[DAOs / Drift queries]
    D --> A[AppDatabase]
    A --> S[(SQLite)]
    B[GetX Bindings] -. injects .-> C
    B -. connects contracts to implementations .-> I
    B -. reuses initialized instance .-> A
```

Arrows show dependencies, not the direction of every data event. At runtime a controller calls a repository contract; dependency injection supplies the concrete Drift implementation. Database results return through the repository, not directly into views.

| Component | Responsibility | Boundary |
| --- | --- | --- |
| Views and widgets | Render state, collect input, native field validation feedback, dialogs and navigation | No direct database queries or duplicated financial formulas |
| GetX controllers | Application/business validation, operation coordination, projected balance, observable state, loading/error outcomes | Depend on repository contracts; no Drift tables, SQL or Hive APIs; no widget trees |
| Domain models / money helpers | Storage-independent transaction, category, account and preference values; exact parsing and pure financial formulas | No widget, routing or database orchestration |
| Repository contracts | Expose domain-level reads, writes, aggregates and streams | No generated Drift row types or storage-specific errors in public contract |
| Drift repositories | Implement contracts, map persistence records, coordinate database operations and translate failures | No UI or independent product-policy changes |
| DAOs / queries | Typed SQL CRUD, joins, filters, aggregates and watch queries | No screen logic |
| AppDatabase | Connection, tables, constraints, schema versions and migrations | One shared initialized production connection |
| Bindings | Register/inject dependencies and control lifetimes | No duplicate shared state owners |

A repository interface makes persistence replaceable at the controller boundary, not automatically migration-free. Future storage changes may still require mapping changes, schema evolution and data migration.

## 3. Source organization

Reuse the existing `lib/` structure, widgets, naming conventions and routing patterns. The following is a logical target layout, not an assertion that these paths exist or a mandatory exact file/class inventory. Repository and database responsibilities are new; their final placement/names must be reviewed against the actual checkout during implementation.

```text
lib/
  main.dart                 # bootstrap and initial route selection
  bindings/                 # app-wide and route-scoped injection
  controllers/              # transaction, form, category, financial,
                            # settings, onboarding, navigation responsibilities
  domain/                   # pure Dart business models and money rules
    models/                 # Transaction, Category, Account, AppSettings, types
    money/                  # exact USD amounts and checked financial formulas
  models/                   # existing Hive models and adapters during the cutover
  repositories/             # contracts and Drift implementations
  database/                 # AppDatabase, tables, DAOs, generated code
  routes/                   # named routes and GetPage entries
  utils/                    # general-purpose helpers and existing currency formatting
  views/                    # Welcome, shell, Home, Transactions, Categories,
                            # Settings, Transaction Details, shared Add/Edit
  widgets/                  # reusable fields, category icons, dialogs, cards
  services/                 # reuse only if justified by actual responsibilities;
                            # HiveService is not a target persistence dependency
test/                       # unit, database and widget tests
  domain/
    models/                 # Phase 1 domain model tests
    money/                  # Phase 1 USD amount and financial formula tests
 integration_test/          # final QA: critical complete app journeys
 docs/                      # current engineering contract and evidence
```

Phase 2 implements pure Dart interfaces under `lib/repositories/` and their Drift implementations, row mapping and error translation under `lib/repositories/drift/`. `lib/database/` owns the table declarations in `tables/`, the category and transaction DAOs in `daos/`, the native connection factory, seed data and `AppDatabase`. `lib/bindings/drift_repository_binding.dart` assembles these dependencies. `build.yaml` scopes Drift and the combining builder to database sources. Generated files are tracked beside the declarations, and `drift_schemas/drift_schema_v1.json` captures the initial schema. The controller and view entries above describe the target.

## 4. Domain model and logical relational schema

### 4.1 Entity-relationship diagram (approved logical schema)

```mermaid
erDiagram
    ACCOUNT ||--o{ TRANSACTION : contains
    CATEGORY ||--o{ TRANSACTION : classifies
    ACCOUNT {
        string id PK
        string name
        string type
        int openingBalanceCents
    }
    CATEGORY {
        string id PK
        string name
        string type
        string iconKey
        bool isDefault
        bool isActive
    }
    TRANSACTION {
        string id PK
        int amountCents
        string type
        string accountId FK
        string categoryId FK
        date date
        string note "optional"
    }
    SETTINGS {
        string key PK
        value value
    }
```

The ERD is logical, not executable SQL. `string`, `date`, `bool`, and `value` describe domain concepts; actual SQLite encodings, Drift generated classes and key representations are defined in the database feature plan. Settings is independent; no fabricated foreign key is needed. `TRANSACTION` denotes the unified movement entity, not a prescribed SQL identifier. Category type compatibility also requires the composite FK described below; the single category relationship in the ERD represents the same association.

### 4.2 Entity responsibilities

| Entity | Logical attributes and rules |
| --- | --- |
| Account | `id`, `name`, `type`, `openingBalanceCents`. One default Cash account in Task 2. Opening balance is initialized once, non-negative, exact USD cents, within the individual amount limit. No stored current balance. |
| Category | `id`, `name`, `type` (income/expense), `iconKey`, `isDefault`, `isActive`. Stable identity; normalized name unique within type, including inactive records. |
| Transaction | `id`, `amountCents`, `type` (income/expense), `accountId`, `categoryId`, `date`, optional `note`. Positive exact cents; type determines financial direction. Preserve ID/account on edits. |
| Settings | Logical key/value preferences for theme, reporting currency, exact manual exchange rate and onboarding completion. No assumed market rate. Actual representation follows ADR-027; do not carry over obsolete Hive symbol-only keys as the target contract. |

A transaction belongs to exactly one account and one category; an account/category may have zero or many transactions. There is no separate Income or Expense table, persisted balance/totals table, category snapshot, debt table or transfer table. Opening balance is not a transaction and never appears in normal history or monthly net.

Phase 1 implements these domain values as immutable Dart classes in `lib/domain/models/`. `transaction.dart` holds the movement and its references, `category.dart` holds stable identity and lifecycle flags, and `transaction_type.dart` provides the shared income/expense enum. `account.dart` holds the Cash opening amount. Account and transaction constructors use `lib/domain/money/usd_amount.dart` to validate cents. `app_settings.dart` holds typed preferences and an optional positive rate in hundredths of LBP per USD. Light, USD, an absent rate, and incomplete onboarding are the initial values. An LBP preference requires a configured rate. The domain has no framework or storage imports. The current runtime still loads the original Hive models and adapters.

Constructors validate required values that can be checked from one record. Database relationships, category lifecycle operations including FR-44, and local-calendar date and note rules at the transaction save boundary follow in their respective phases. The domain category holds the editable label separately from the immutable reference used by transactions.

### 4.3 Integrity and constraints

| Invariant | Enforcement |
| --- | --- |
| Identity and required values | Primary keys; NOT NULL for required fields; nullable note; required foreign keys for account/category. |
| Monetary storage | SQLite INTEGER and Dart int for authoritative cents; ensure integer-valued data and checks for positive transaction amounts / non-negative opening balance, bounded by 99,999,999,999 cents per individual input. Application validates exact parsing before write. |
| Valid type | Constrain transaction/category types to income or expense; Cash is the supported account type in this scope. |
| Matching category | Composite FK from `(categoryId, type)` to category `(id, type)`, with a corresponding unique parent key; also validate at application level. Update type and category together in one record change. |
| Referential integrity | Enable SQLite foreign-key enforcement for the connection. Restrict referenced account/category deletion; no cascading deletion of historical transactions. |
| Unique category name | Trim and apply consistent case-insensitive normalization; enforce uniqueness by type across active and inactive records in the database and application. Exact normalization representation/constraint implementation to be reviewed and tested, not delegated to inconsistent UI-only checks. |
| Category lifecycle | Only active custom categories can be renamed. Default categories are protected from rename and deactivation. New assignment requires an active matching category. A transaction edit can keep its own inactive category under the approved rule. Do not use a blanket active-only FK/constraint that invalidates historical records. |
| Local date and note | Application rejects future local calendar dates, defaults to today and limits optional notes to 200 characters. Category names are non-empty and at most 30 characters. |
| Cash initialization | Initialize once and persist onboarding completion atomically; no duplicate account and no reset on relaunch. |

`isActive` governs new selections, not whether a historical transaction exists. Negative **current** balances are valid; no non-negative-current-balance constraint or hard insufficient-funds check. Checks must be compatible with the approved warning/confirmation rule.

#### Physical schema in Phase 2

Schema version 1 uses four tables. Fields are required except for the two fields identified as nullable below. Type and preference codes are explicit text labels. Flags are SQLite integers checked to 0 or 1.

| Table | Columns and constraints |
| --- | --- |
| `accounts` | `id TEXT` primary key fixed to `cash`, nonblank `name TEXT`, `type TEXT` fixed to `cash`, and integer `opening_balance_cents` from 0 to 99,999,999,999. |
| `categories` | `id TEXT` primary key, trimmed `name TEXT` of 1–30 characters, normalized `name_key TEXT COLLATE BINARY`, `type TEXT` of `income` or `expense`, and nonblank `icon_key TEXT`. `is_default` and `is_active` track lifecycle. Defaults must be active. `UNIQUE(type, name_key)` covers active and inactive rows. `UNIQUE(id, type)` supplies the parent key for the composite transaction reference. |
| `transactions` | `id TEXT` primary key, `account_id TEXT` referencing `accounts(id)`, and `(category_id TEXT, type TEXT)` referencing `categories(id, type)`. Both references restrict updates to referenced keys and deletes. `amount_cents INTEGER` is checked to 1–99,999,999,999. `local_date TEXT` is a canonical `YYYY-MM-DD` calendar date, checked by pattern and a NULL-safe SQLite date round trip. Nullable `note TEXT` is limited to 200 characters. |
| `settings` | `id INTEGER` primary key fixed to 1, `theme TEXT` of `light` or `dark`, `reporting_currency TEXT` of `usd` or `lbp`, nullable `lbp_per_usd_hundredths INTEGER` checked positive when present, and `onboarding_completed INTEGER`. The initial values are light, USD, absent rate and incomplete onboarding. LBP requires a saved rate. |

The persisted date represents a civil day and maps to a local `DateTime`. Future-date validation remains part of the transaction save workflow. `normalizeCategoryName()` trims the name, validates its length and derives the lowercase key using Dart's language-independent mapping. Seed inserts and repository name lookups use this function. Future category creation, renaming and migration backfills must use it to derive both fields together. Reactivation must use it to derive the lookup key and then preserve the existing category's ID, name, key and icon. The FK allows an inactive category to keep its historical transactions. Active-category eligibility and default rename protection are enforced in their later write operations.

### 4.4 Default records and identity

- Expense defaults: Food (`food`), Transport (`transport`), Bills (`bills`), Shopping (`shopping`); preserve these established IDs.
- Income defaults: Salary (`salary`, `wallet`), Freelance (`freelance`, `wallet`), Sales (`sales`, `tag`), Gift (`gift`, `tag`), and Other (`other_income`, `category` fallback).
- Seed defaults idempotently; do not replace existing records or create duplicates on startup. Protect defaults from rename and deactivation.
- Generate a new identity only for a genuinely new record (the existing project uses `uuid` for custom categories and expenses). Editing a transaction retains its ID. Reactivating a category retains its original ID, name and icon.

## 5. Repository contracts, dependency injection and state ownership

### 5.1 Contract capabilities (not fixed method signatures)

| Responsibility | One-time operations (`Future`) | Reactive operations (`Stream`) |
| --- | --- | --- |
| Transactions | Find by ID, load existing values for edit/delete, create/update/delete, obtain current validation snapshot | History with type/category/date filters; required financial aggregates |
| Categories | Validate/find, create or reactivate, rename active custom, deactivate | Active categories by type; history/filter categories including inactive with historical records |
| Account / initialization | Read initialized Cash, confirm opening balance and persist onboarding state atomically | Account/financial data as needed by the shared balance state |
| Settings | Load and persist theme, currency and rate | Use GetX preference observables; no compulsory database stream for every preference |

These are capabilities and logical responsibility groups. They do not prescribe a repository per table, identical DAO/repository APIs, or a specific number of interfaces. Aggregate queries may belong with the transaction/financial repository according to the feature plan. Multi-table atomic initialization must remain within one database operation boundary rather than separate independently committed writes. Repositories return domain data and explicit application outcomes. Read-missing is distinct from a storage error; successful writes are not reported until persistence succeeds.

Phase 2 implements one-time reads through `findCash`, `findById` for categories and transactions, category `findByName`, `getSettings` and `getCashLifetimeTotals`. Category DAO owns normalized lookup and default inserts. Transaction DAO owns movement lookup and the mapped lifetime query. Account and Settings use single-row typed database queries. Missing results return null where allowed. After the read, the row mappers construct the existing domain objects from generated `*Row` records. The mapping boundary translates persisted format, argument and range validation failures to `RepositoryFailureKind.invalidData` and keeps the original cause and stack trace. Missing required Settings is also invalid data. Caller validation runs separately. Storage and aggregate-overflow failures are translated at the query boundary.

### 5.2 DI lifecycle (retained GetX rules)

`DriftRepositoryBinding.initialize` awaits `AppDatabase.initialize` before returning a binding. On initialization failure the binding closes the database and propagates the original error. The root app holds the initialized binding for read retries and owns database shutdown. Once a valid startup route is known, `AppBinding` registers the same database and all four repository interfaces with GetX alongside the existing Hive dependencies. Startup and `OnboardingBinding` use the same `AccountRepository` instance. The production connection factory uses `drift_flutter` to open `violet_expense_tracker.sqlite` on a background isolate. Tests inject an executor.

```mermaid
sequenceDiagram
    participant O as Phase 2 test or future app owner
    participant B as DriftRepositoryBinding
    participant D as AppDatabase
    participant S as SQLite connection
    participant R as TransactionRepository
    participant Q as TransactionDao
    O->>B: Initialize with one executor
    B->>D: Await initialization
    D->>S: Open v1 and verify foreign keys
    D->>S: Seed categories and Settings in one transaction
    B-->>O: Initialized binding
    O->>B: Register shared database and repository interfaces
    O->>R: getCashLifetimeTotals()
    R->>Q: Read the mapped lifetime query once
    Q->>S: Run integer SUM query via AppDatabase
    S-->>Q: SQL result or error
    Q-->>R: Typed totals, absent row, or storage error
    R-->>O: Totals, null for missing Cash, or RepositoryException
```

The target startup lifecycle will use these responsibilities:

1. `main.dart` initializes Flutter and the shared AppDatabase; prepares repositories, loads SQLite settings and initialization state before selecting the initial route.
2. `AppBinding` registers the same initialized app-wide dependencies once with `Get.put`, including shared database/repository implementations and preloaded `SettingsController`. Do not initialize another database in a controller or binding.
3. Route Bindings use `Get.lazyPut` for route-scoped controllers. Constructor injection supplies required contracts; `Get.find` is used at the assembly boundary rather than hidden throughout business logic.
4. Main-shell controllers remain available while Home, Transactions, Categories and Settings need their shared state. Details resolves the existing appropriate controller; do not create a second owner of transaction data merely because a route opens.
5. Add/Edit receives fresh route-local state for each entry. Load edit values by stable transaction ID; distinguish missing from failure. Dispose temporary controllers, text controllers, workers and subscriptions on teardown. Do not use permanent form state or rely on `fenix` recreation to retain drafts.

### 5.3 Application state

| Logical owner | State and responsibility |
| --- | --- |
| Transaction/history controller | History subscription, applied filters, CRUD coordination, operation/loading/error state; use current persisted record for edit/delete. |
| Financial summary responsibility | Lifetime income/expense aggregates, opening balance, monthly totals, derived current balance/net. Shared application state independent of history filters. |
| Category controller | Active typed lists, filter availability, creation, reactivation, renaming, deactivation and validation. No bulk reassignment. |
| Form controller / native form | Transient input, selected type/category/date, edit loading, validation and save outcomes. Changing type clears incompatible category. |
| SettingsController | App-wide single owner of `Rx<ThemeMode>`, reporting currency and rate; persist before applying, retain previous preferences on failure. |
| Onboarding controller | Validate confirmed USD input, call atomic initialization and expose saving and error state. Welcome keeps the draft and navigates after success. |
| Main navigation | Selected tab, not financial persistence. |

The table describes responsibilities, not a mandate for separate controllers per row. Keep existing conventions and avoid duplicate subscriptions or state owners. Flutter `Form`/validators handle local field feedback; transient UI drafts may use local widget state. GetX observables and targeted `Obx` handle reactive application state. `GetBuilder`/`update()` are not required; Drift does not replace GetX or native form validation.

## 6. Startup, SQLite lifecycle and persistence

```mermaid
flowchart TD
    A[Launch / initialize Flutter] --> T[Load existing Hive shell preferences]
    T --> B[Open shared versioned SQLite database via Drift]
    B --> C[Enable integrity constraints and ensure defaults idempotently]
    C --> D[Read the SQLite completion flag and Cash in one transaction]
    D --> E{Cash initialized and onboarding complete?}
    E -->|Yes| H[Reuse saved account and open main shell]
    E -->|First use| F[Welcome: USD opening balance prefilled 0.00]
    E -->|Missing or inconsistent setup data| K[Startup error with Retry]
    T -->|Failure| K
    B -->|Failure| K
    D -->|Read failure| K
    F --> G[Validate and explicitly confirm]
    G --> I[Atomic Cash initialization and onboarding completion]
    I -->|Success| H
    I -->|Failure| J[Preserve input and show retryable error]
    J --> F
```

Database opening/read failure is an explicit recoverable error, not proof of a fresh install. Initialization must distinguish missing state from failure; do not reset a saved opening balance to recover an error. If startup finds inconsistent state, do not navigate as though initialization succeeded or overwrite an existing account. Recovery must preserve already saved data and respect the atomic initialization contract.

- **No Hive-to-SQLite migration or import.** Existing Hive records are confirmed development test data (C-05). Start a fresh SQLite database. Do not use the legacy Hive completion flag to bypass SQLite Cash initialization. No automatic deletion of old Hive files is authorized or needed. Old Hive records/preferences are not imported.
- Opening balance is prefilled `$0.00`; explicitly confirm zero or a valid non-negative USD amount. After initialization, it remains unchanged in Task 2. No correction/adjustment flow.
- Seed categories idempotently. Initialize the Cash account and onboarding-completion setting as one atomic unit on confirmation. Failure must not leave partial completion or a duplicate account on retry.
- `AppDatabase` creates v1 and its initial Settings row in the same creation transaction. It checks foreign keys on each open and seeds the nine default categories idempotently in a separate transaction. A missing Settings row in an existing database remains missing and reaches the startup error path. The v1 schema is unchanged.
- `readInitializedCash()` uses a single SQLite transaction for both reads. It returns first use only when Settings exists and records incomplete onboarding, with Cash absent. `initializeCash()` rechecks that state in its write transaction. It returns the existing account when setup is complete, or inserts Cash and updates only the completion flag. A failed or ignored update rolls back the insert. Expected storage failures use the existing repository translation, and domain row mapping remains a separate error boundary.
- Startup shows a retryable error for legacy Hive open or preference failures, SQLite open/read failures, and inconsistent setup. After a SQLite read failure it reuses the initialized connection. Legacy Hive crash recovery that could truncate damaged data is disabled during open, and retry can finish incomplete default-category seeding.
- Retain the saved theme and valid reporting preferences across subsequent SQLite launches. Initial defaults are Light and USD. Apply saved theme before the first screen using `GetMaterialApp`; on successful changes use `Get.changeThemeMode`.
- Use versioned SQLite schema support. Future SQLite schema changes affecting real data require an explicit safe upgrade and migration tests. This is distinct from the rejected Hive import for Task 2.
- No destructive fallback, automatic database reset or fabricated migration evidence.

## 7. Financial calculations, validation and precision

### 7.1 Authoritative representation (ADR-018 / C-03)

Use integer USD cents for transaction amounts, opening balance, sums and financial formulas. Parse the USD input from its text representation without a binary floating-point money intermediate. At most two fractional digits; reject malformed, non-finite, excessive-precision or out-of-range values rather than silently rounding. An individual transaction is 1 to 99,999,999,999 cents inclusive; an opening balance is 0 to the same maximum. Display USD with two decimal digits. The individual-input maximum is not an aggregate balance limit.

Integer cents and exact Decimal can both be accurate at the required scale; native Dart integer and SQLite INTEGER/SUM support motivate the approved choice. Checked arithmetic is necessary even for integers. Handle SQL aggregate overflow explicitly, check projected balance/aggregate ranges and conversion intermediates before producing an invalid result or persisting an unsupported financial operation. Do not fall back to `REAL`/floating sums for authoritative calculations. Implementation must demonstrate range safety, including intermediate calculations, rather than assume the input cap alone is enough. Exact safe arithmetic implementation is reviewed in the money/database feature.

`UsdAmount` parses the whole and fractional digits from text, pads the fraction to two digits, and removes leading zeroes before checking the significant digit count. Both text parsing and model construction use the same individual bounds. Malformed text or excess precision raises `FormatException`; an unsupported amount raises `RangeError`. Signed USD display widens the input to `BigInt` before taking its magnitude, then uses integer quotient and remainder to format two digits even at the minimum signed value.

### 7.2 SQL aggregates and Dart formulas (ADR-028)

Use filtered SQL integer aggregation through Drift for Home: lifetime income and expenses by Cash account, and income/expenses in the current local calendar month. Return the aggregate values, not all movement rows solely for totals. Empty sums are zero; query errors are not zero. Monthly expense distribution uses category identity/label through the relationship, including inactive categories with movements, in final reporting.

```text
signedEffect(transaction) = +amountCents for income
                          = -amountCents for expense

currentBalance = openingBalanceCents + lifetimeIncomeCents - lifetimeExpenseCents
monthlyNet = monthlyIncomeCents - monthlyExpenseCents
projectedBalance = currentBalance - oldSignedEffect + newSignedEffect

showDeficitWarning = projectedBalance < 0 AND projectedBalance < currentBalance
```

For add, old effect = 0. For delete, new effect = 0. For edit, reverse the old persisted effect then apply the proposed effect, even when changing type. No additional transaction is created for the reversal. All formula inputs use USD cents, not rounded display equivalents. The opening balance is excluded from monthly income and net. History filters do not change Home totals or charts.

`lib/domain/money/financial_effects.dart` implements the signed effect, balance, net, projection, and warning predicate as pure Dart functions. Formula operands are widened to `BigInt` before arithmetic. The exact final result is checked against the signed 64-bit range before conversion to `int`. An out-of-range result raises `RangeError`. Exact wider intermediates allow a representable final result.

`TransactionDao.lifetimeTotals` selects the Cash account by ID and left joins its transactions. Two conditional integer `SUM` expressions return income and expense cents. `COALESCE` returns zeros for an existing Cash account without movements. A missing account returns no row. An integer SUM overflow raises an explicit repository failure. Phase 5 must check prospective income and expense totals independently, then check projected balance and revalidate before the confirmed write. Phase 6 can watch the same selectable, which declares both account and transaction table dependencies.

The current Home Cash card uses a one-time read: `CashBalanceController`, registered by `MainBinding`, retrieves the account through `AccountRepository.findCash()` and lifetime amounts through `TransactionRepository.getCashLifetimeTotals()`. It passes the exact `Decimal` values to `currentBalance()` and exposes loading, missing-account, balance and repository-failure state through GetX observables for a targeted `Obx`. The card formats USD with `UsdAmount.format()`. It refreshes on initialization, manual retry and successful transaction additions, edits and deletions. The lifetime totals query is a one-time read, so this is not continuously synchronized. The existing Home expense history still uses Hive and is not used to calculate the Cash figures.

Use consistent local calendar day/month boundaries for grouping, inclusive date-range filters and current-month queries; the effective stored transaction date determines membership, not creation time or edit time. Refresh/rebind month-dependent queries when the month changes, including returning to the app after a month boundary. Exact date encoding and refresh mechanics are implementation details; test boundaries.

### 7.3 Add / edit / delete flow (ADR-020/021)

**Implemented repository flow (Phase 5 increment).** `TransactionDao` reads and watches history by descending local date with ID as the tie-breaker. `DriftTransactionRepository` uses the shared connection for the saved row, category, Cash opening balance, existing lifetime totals query and write. The query accumulates exact `Decimal` values in Dart. The repository uses the shared financial helpers to calculate the current and projected balances from the saved and proposed records.

`addTransaction` takes a domain transaction with a fresh caller-supplied ID. `updateTransaction` changes only editable fields. `deleteTransaction` always returns a confirmation request. Adds and edits return one when the projection creates or worsens a deficit. The caller can discard the request or pass it to `confirmTransaction` after approval. Confirmation rereads and validates the data in a fresh database transaction. A changed target or balance preview returns a renewed request. Missing targets and invalid assignments raise validation errors. The Add form and confirmation dialog use this contract.

**Implemented controller flow.** `MainBinding` lazily creates one `TransactionController` with the existing `TransactionRepository`. Its `transactions` list follows `watchTransactions()`. Failed or unexpectedly completed streams retain the latest history and expose a retry. Retry cancels the previous listener before subscribing again. Disposal cancels the listener.

Add, edit, delete and approval share `isSaving` and `writeError`. Only `TransactionSaved` signals success. A `TransactionConfirmationRequired` result becomes the pending request and blocks unrelated submissions. The UI passes that exact request to `confirmTransaction` or `cancelConfirmation`. Renewed requests replace the old preview and require fresh approval. Cancellation clears the pending state locally. A storage failure allows explicit retry. A validation failure clears invalid approval and returns the repository message for correction.

**First transaction UI increment.** `TransactionsView` consumes the shared history and typed categories through targeted `Obx` builders. It groups matching records by local day and accumulates separate exact daily amounts. The local type filter leaves Cash totals independent. History resolves active and inactive labels by ID. `TransactionFormView` uses the active category getters for assignments. One route-local draft owns the text controllers, selected type, category, date and UUID. The form uses the shared Cash domain ID, amount parser and confirmation result. It locks the draft across the write and any renewed dialogs. Failed approval releases the matching pending request so an edited draft can be submitted for fresh validation. The shell handles success feedback and a one-time Cash refresh after the form returns success.

**Edit and Delete.** Details opens `TransactionFormView.edit` by ID. The form reads the unfiltered watched record and initializes a keyed draft once so stream updates preserve input. Updates reuse the original transaction and account IDs. `resolveTransactionWrite` handles previews for all three writes. It passes the exact pending request to `confirmTransaction` and asks again for each replacement. Details triggers one Cash refresh after a successful edit or deletion. Returning to the mounted history preserves its filters.

```mermaid
flowchart TD
    A[Collect add/edit input or request delete] --> B[Validate business rules and read current persisted state]
    B --> C{Valid and available?}
    C -->|No| X[Show validation / not-found / retryable error]
    C -->|Yes| D[Calculate checked projected balance]
    D --> E{Creates or worsens negative balance?}
    E -->|Yes| F[Get.dialog: deficit warning and confirmation]
    E -->|No| G[Ordinary deletion confirmation if deleting]
    F -->|Cancel| N[No database write]
    G -->|Cancel| N
    F -->|Confirm| H[Confirmed mutation]
    G -->|Confirm or no dialog needed| H
    H --> I[Revalidate relevant current state and persist atomically]
    I -->|Failed| J[Retain input/state; report error]
    I -->|Succeeded| K[Drift streams emit updated data]
    K --> L[Controllers update observable state and UI]
```

Deletion always requires confirmation; a deficit warning may be combined with that confirmation if the consequences are clear. Dialog arrangement belongs to the approved behavior in DESIGN.md. The repository result exposes the warning decision through the shared financial predicate. Planned presentation uses `Get.dialog` to obtain explicit confirmation. Do not keep a database transaction open while waiting for user input. Protect against duplicate submissions and stale previews: before committing, revalidate the relevant persisted state and financial effect; if the warning being confirmed no longer represents the operation, require appropriate confirmation again. These are correctness safeguards for the already approved confirmation and atomicity rules, not a new feature. No hidden writes on preview or cancellation.

| Operation | Persistence effect |
| --- | --- |
| Add | One new transaction with stable new ID and active compatible category, after validation/confirmation. |
| Edit | One update of the existing ID and Cash account, with amount/type/category/date/note; validate category and projected effect. |
| Delete | Permanently remove the selected transaction after confirmation; use old persisted effect for projection. |

After success, derive actual state from persisted records and reactive aggregates. Preview values are not independently persisted or treated as a successful balance update. On failure, preserve existing record(s), form/Details state and retry path; never give false success feedback.

### 7.4 Required example: first expense without money

| Step | Authoritative current balance | Expected behavior |
| --- | ---: | --- |
| Confirm opening $0.00 | 0 cents | Cash initialized; no history transaction |
| Enter $50.00 expense | 0 cents | Projected -5,000 cents; show warning |
| Cancel | 0 cents | No transaction written |
| Retry and confirm | -5,000 cents | Expense saved; negative balance permitted |
| Later add $200.00 income | 15,000 cents | Income saved; balance improves |

Opening balance stays 0 cents throughout. No preceding income or positive balance is required. Other cases: opening $100 and expense $60 yields $40; editing that expense into a $60 income yields $160 with the same ID. Opening $100 plus $700 income minus $150 expenses yields $650 balance and $550 monthly net if both movements are in the current month. A balance-improving or neutral change does not require a deficit warning even when the balance remains negative. Ordinary deletion confirmation still applies.

## 8. Reactive retrieval, history and category lifecycle

### 8.1 Reactive data flow (ADR-030)

```mermaid
sequenceDiagram
    participant V as View
    participant C as GetX controller
    participant R as Repository contract / implementation
    participant D as Drift DAO / AppDatabase
    V->>C: Subscribe/render feature state
    C->>R: Request watched query
    R->>D: watch()
    D-->>R: Initial query result
    R-->>C: Stream of domain result
    C-->>V: Rx state / targeted Obx rebuild
    V->>C: Confirm valid mutation
    C->>R: Persist operation (Future)
    R->>D: Atomic write
    D-->>R: Committed result
    R-->>C: Successful outcome
    D-->>R: Updated watched result
    R-->>C: Stream update
    C-->>V: Updated observable state
```

The sequence is conceptual; do not depend on a specific event delivery order between the write Future and the stream emission. Only committed state may appear as successful persisted data. Drift observes relevant database changes and reruns watched queries when appropriate; GetX observes controller state and updates UI. A relevant table change may cause a query to rerun even if the final result is unchanged. Avoid duplicate watches, redundant manual reloads and stale subscriptions. Dispose subscriptions on owner teardown; replace obsolete filtered queries safely. `get()` is for one-time reads, including validation and startup. Rate/currency changes reformat existing values, not rewrite transactions or requery them solely for display conversion.

### 8.2 History query and display

**Implemented history.** The three tab pages read the same `TransactionController.transactions` list and the category labels from `TypedCategoryController`. Flutter's inherited tab selection and local filter state belong to the history view. The filter dialog stages category IDs and local date bounds until Apply. Switching type drops incompatible IDs and retains the dates. Active categories of that type and inactive categories referenced in history are eligible. Each tab filters before grouping by local day and adding the visible Decimal amounts. A `TransactionTile` receives a callback that opens the named Details route with the stable ID. Details resolves that ID against the unfiltered stream and follows the same category labels. The form and filter date pickers share a local-day upper bound of today. The Drift repository validates local dates for both creation and updates.

- Use the Cash account's unified transactions. Join category information by stable ID and matching type; do not exclude inactive categories from historical rows.
- Apply All/Income/Expense, selected category IDs and inclusive local date range together. Category choices respect the selected type; historical filters include inactive categories with recorded movements.
- Sort newest first by transaction date, group by local day. Separate daily income and expense totals are derived from the matching filtered records (C-08), not a single daily net. Use checked integer arithmetic; never sum rounded LBP display lines.
- Preserve first-time empty, filtered-empty, loading and retryable error states. Distinguish genuinely empty data from a failed query. Render history with lazy list construction and targeted reactive regions.
- Home financial summaries and charts use their own query scope, independent of history filters. Do not share filtered history totals as the Home source of truth.

### 8.3 Category lifecycle (ADR-017/019, C-07)

| Scenario | Required result |
| --- | --- |
| Add a distinct valid name/type | Create active category with new identity |
| Add a normalized name/type already active | Reject duplicate |
| Add a normalized name/type already inactive | Reactivate the existing record; retain ID, name and icon even if another icon was supplied |
| Deactivate custom category | Set `isActive` false; keep category row and all linked transactions unchanged |
| Deactivate default | Reject |
| Rename active custom category | Validate the trimmed non-empty name (maximum 30 characters) and check for a case-insensitive conflict with any other category of the same type, including inactive records. Update the name while preserving ID, type, icon and active status. |
| Rename default or inactive category | Reject |
| New transaction or category change | Require active category matching transaction type |
| Edit existing transaction with inactive original category | May retain that category without reactivation if type remains compatible; changing type requires a new active compatible category |

Creation, reactivation and rename use the same application and database uniqueness rules. The rename operation validates eligibility and updates the category record within the repository write boundary. A failed rename preserves the saved name and offers a retry. History, filters and reports read the category name through the existing relationship, so their labels reflect committed renames. Transaction IDs, category IDs, amounts, financial classifications and balances are preserved. A transaction's assigned category is changed through transaction CRUD. Category icon/type edits, physical deletion, bulk reassignment and name snapshots remain outside scope.

## 9. Reporting currency and preferences (ADR-023/024, C-04)

USD is the only input, accounting and storage currency. Reporting currency is USD or LBP; USD is initial. No default exchange rate is invented. Settings accepts a positive exact fixed-precision LBP-per-USD rate with at most two fractional digits. Reject invalid/over-precision input or unsupported numeric ranges; persist valid settings before applying. If there is no valid rate, require configuration before enabling LBP and retain USD display. Changes survive subsequent SQLite launches. On failure, keep the previous valid settings and offer retry.

```mermaid
flowchart LR
    A[Authoritative USD cents] --> B[Central exact formatting / conversion]
    P[Saved reporting currency and manual rate] --> B
    B --> C[USD: two decimal places]
    B --> D[LBP: nearest whole pound, ties away from zero]
```

The conversion rule is `USD cents / 100 × LBP-per-USD rate`; round only the final LBP display to the nearest whole pound, ties away from zero. An exact fixed-precision representation is required. For example, if a scaled integer rate with two decimal digits is chosen, the exact conversion fraction is `cents × scaledRate / 10,000`; intermediate multiplication must be checked or computed in a sufficiently wide exact representation before rounding. This example illustrates the approved semantics, not a required physical Settings encoding. Avoid binary floating-point intermediates for financial conversion. Centralize formatting so every read-only amount follows the same rules. Rendering helpers must not call controllers or access the database.

| Test vector | Expected result |
| --- | --- |
| 1,050 cents, rate 90,000 | 945,000 LBP |
| 1,050 cents, rate 89,500.50 | 939,755 LBP (exact 939,755.25) |
| +1 cent and -1 cent, rate 50 | +1 LBP and -1 LBP (half ties away from zero) |
| Change rate or currency | Original cents, records and USD totals unchanged |

Apply to balance, monthly totals/net, daily totals, transaction history/Details and both charts. Add/Edit and opening-balance inputs are always explicitly USD. Historical equivalents change with the current rate. Display totals are converted from authoritative totals, not from the sum of individually rounded display rows. No live rate provider, rate history or mixed-currency accounting. Exact physical rate encoding and supported rate/intermediate bounds remain technical work under ADR-023, not new product policy. If chart rendering requires floating-point coordinates, those are presentation values only; authoritative amounts and labels remain based on exact financial values.

## 10. Routes, screen responsibilities and reports

Retain GetX named routes, route constants and `GetPage` definitions. Inspect `lib/routes/app_routes.dart` and `lib/routes/app_pages.dart` before changes. The names below identify route roles, not new prescribed paths; update existing route references consistently during feature implementation.

| Destination | Task 2 responsibility |
| --- | --- |
| Welcome | First-use opening balance, explicit confirmation, retryable initialization; no authentication |
| Main shell | Four tabs: Home, Transactions, Categories, Settings; shared controllers retained as needed |
| Home | Current Cash balance prominently displayed; current-month income, expenses and net; accessible Add Transaction action; both charts in final reporting phase |
| Transactions | Unified grouped history, filters, daily income/expense totals, Details navigation, loading/empty/error states |
| Categories | Separate income/expense categories, creation, active custom renaming, deactivation and reactivation, with protected defaults |
| Settings | Theme, reporting currency USD/LBP, manual rate; persist-before-apply behavior |
| Transaction Details | Read selected transaction by ID; display type, amount, category, date, note; Edit/Delete; distinct not-found or retryable error |
| Shared Add/Edit | USD form with type, active compatible category (or permitted retained inactive category), date default today, optional note, inline validation, confirmation and retryable failure behavior |

Bottom-navigation destinations remain child views of the shell as appropriate to the existing design. Details and Add/Edit follow the existing named-route approach with scoped form state. Keep native controls, category icon rendering, semantic theme values and responsive design. Exact visual copy, route names and chart presentation are implementation/design details, not new requirements. Do not claim pixel fidelity or device verification without evidence.

### Final reporting phase (ADR-025, C-06)

After core transactions, financial calculations and summaries are implemented and verified, deliver both current-local-month charts on Home:

1. Income-versus-expense comparison, sourced from current-month income and expense aggregates.
2. Retained expense-category pie chart, sourced from current-month expense sums grouped by category identity, including inactive categories with recorded expenses.

Both use the selected reporting currency for displayed amounts and appropriate empty states when applicable. Zero totals are valid and are not a database failure. Do not reuse history-filtered totals for these reports. Reuse the existing chart package/components where appropriate and verify compatibility. Exact comparison chart presentation and layout do not change the already approved two-chart scope. Advanced reports remain deferred.

## 11. Performance, error handling and verification

### 11.1 Performance and query design (ADR-031)

Use SQL aggregation and filtering for summaries and history, selective `watch()`/`get()`, lazy list rendering, targeted `Obx`, and a shared initialized connection. Phase 2 retains the primary-key and unique-constraint indexes. In a 20,000-movement Cash fixture, SQLite used the account primary key and scanned the transaction table for the lifetime totals with and without the candidate `(account_id, local_date DESC, id DESC)` index. The normalized category lookup used `(type, name_key)`. Evaluate transaction date and category indexes when the corresponding filtered or sorted queries exist. See QA.md for the query-plan evidence.

Retain PRD NFR-01 startup under 3 seconds on mid-range Android, NFR-02 save plus UI update under 500ms (proposed measurement starts at final confirmation, excluding user decision time), and NFR-03 320–430px responsive layouts. Test actual performance; test pass alone is not evidence of timing targets.

### 11.2 Failure and consistency rules (ADR-029/032)

- Repositories translate persistence-specific failures into application outcomes. Distinguish missing records, invalid input, confirmation-required, success and storage failure as appropriate; exact result types are implementation choices.
- Validate before persistence, enforce relational integrity, and keep related writes atomic. Do not hold database transactions during dialogs. Never silently overwrite/reset data to recover a read or initialization error.
- UI presents appropriate inline validation or retryable error, keeps input on failed writes and does not navigate or report success as if a mutation completed. A canceled operation has no write. No optimistic persisted balance is reported before success.
- Watch/read failures must not be disguised as empty lists or zero aggregates. Maintain explicit loading/error states and appropriate retry paths; avoid stale data masquerading as current verified results.
- Persist settings before applying; retain previous valid preferences on failure. Startup and Cash initialization preserve the confirmed opening balance, not a reset value.

### 11.3 Testing architecture and CI (ADR-032)

| Test layer | Architecture coverage |
| --- | --- |
| Unit | Exact cents parsing/formatting, bounds/overflow, signed effects, projected warnings, month/net calculations, exact rate conversion; controllers with fake repositories |
| Real Drift/SQLite database | CRUD, relational FK/type integrity, normalized uniqueness, defaults/idempotency, soft deletion, atomic initialization, checked aggregates, filters and persistence; isolated test databases |
| Widget | Forms, type changes, inactive-category rules, first-use setup, warning cancellation/confirmation, Details, navigation, empty/error states and targeted reactive UI |
| Future SQLite migration | Versioned schema upgrades preserve actual saved data when applicable; no Hive import test requirement |
| Flutter integration_test | Critical UI-to-database journeys in final QA, including opening $0 then first expense, edit/delete, currency and persistence, with isolated test data |
| Manual Android | Actual application flows, performance, responsive/device behavior and requested delivery evidence |

Adapt relevant Task 1 regression tests; do not weaken tests or retain assertions for superseded behavior. Preserve existing GitHub Actions push/PR checks for `main` and `develop`: dependency retrieval, LF normalization policy, formatting, analysis with inherited flags, tests with coverage. Add database tests to regular checks. Dedicated Android emulator integration-test job is planned after configuration and verification; do not claim it exists or require an unverified job. Run focused checks during work and full applicable checks before delivery. See QA.md for exact planned scenarios and actual results.

## 12. Implementation boundaries and traceability

The target can be realized incrementally: domain/money foundation, Drift and repository foundation, Cash initialization, typed categories, unified transaction CRUD with warnings, reactive financial summaries, currency preferences, Home/Transactions and navigation, then final reporting and QA. This is dependency guidance consistent with the approved workflow; detailed milestone acceptance and cutover steps belong in MVP.md. Keep the application buildable and testable wherever practical. No unrelated refactor, package additions without justification or external distribution changes are authorized here.

| Active decision | Architecture reference |
| --- | --- |
| BD-01 / ADR-017 | §4, §8.3 category soft deletion |
| BD-02 / ADR-018 | §4, §7.1 monetary representation |
| BD-03 / ADR-019 | §4, §8.2–8.3 category lifecycle |
| BD-04 / ADR-020 | §7.2–7.3 identity and edits |
| BD-05 / ADR-021 | §7.2–7.4 projected balance and warning |
| BD-06 / ADR-022 | §4.3, §7.2, §10 local dates |
| BD-07 / ADR-023 | §9 manual exchange rate |
| BD-08 / ADR-024 | §9 USD accounting/LBP reporting |
| BD-09 / ADR-025 | §8.2, §10 navigation, daily totals, charts |
| AD-01 / ADR-026 | §1–2, §6 Drift and no Hive import |
| AD-02 / ADR-027 | §4, §6 relational schema and initialization |
| AD-03 / ADR-028 | §7 financial calculations |
| AD-04 / ADR-029 | §2–5, §11.2 repository boundaries |
| AD-05 / ADR-030 | §5, §7.2, §8 reactivity and month changes |
| AD-06 / ADR-031 | §11.1 performance and indexes |
| AD-07 / ADR-032 | §11.2–11.3 error handling, testing and CI |

| Clarification | Architecture reference |
| --- | --- |
| C-01 | §2, §5.3, §8.1 — no mandatory GetBuilder |
| C-02 | §4, §6, §7.4 — zero/non-negative opening; negative current allowed |
| C-03 | §4.3, §7.1 — exact cents and individual limit; overflow checks |
| C-04 | §9 — fixed-precision rate and whole-LBP rounding |
| C-05 | §6 — no Hive migration, fresh SQLite, atomic initialization |
| C-06 | §10 — both current-month charts last |
| C-07 | §8.3 — retain original category ID, name and icon |
| C-08 | §8.2 — separate filtered daily income/expense totals |

No additional unresolved business or architecture decisions are introduced. Remaining coding choices (physical schema details, exact package versions, safe arithmetic mechanism, method/class names, query plans, exact visuals and emulator configuration) are the implementation details already identified in DECISIONS.md. Review them in the corresponding feature plan without changing approved behavior. The original Task 1 requirement for both Obx and GetBuilder is historical; C-01 is owner-approved for Task 2, not independently confirmed as a change to an external evaluation rubric.

**Review gate:** Review this target architecture alongside the active PRD and decision register. Codex must subsequently perform a read-only consistency check of the complete aligned documentation against the actual repository. Update implementation status only from actual code, tests and verification evidence. This document does not modify the source, dependencies, tests, Git state or delivery status.
