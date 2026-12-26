# Violet Expense Tracker — Design Specification

**Scope:** Task 2 — offline Income & Cash Tracker.\
**Status:** Owner-approved target interaction specification. Phase 3 startup and Welcome are implemented. Device visual verification remains pending.\
**Authority:** [PRD.md](PRD.md) v2.0.0; active [DECISIONS.md](DECISIONS.md), including ADR-017–032 and C-01–C-08; [ARCHITECTURE.md](ARCHITECTURE.md).\
**Historical visual reference:** [Figma Make preview](https://www.figma.com/make/uRMVYs3ftoCm63REf8s3q2/Design-Violet-Expense-Tracker), as recorded in the original Task 1 DESIGN.md. Historical preview observations are not evidence of a complete source-resource export or final Flutter visual acceptance. Figma redesign and new design-tool inspection are not required for current Task 2 implementation.

## 1. Evidence and design authority

This file defines Task 2 screen responsibilities, user interactions, required states and visual continuity. It is not an assertion that Task 2 screens have been built or that a new Figma design has been approved. Preserve the original Task 1 DESIGN.md in Git history. Superseded decisions and old prototype behavior are historical, not current implementation instructions.

- **Approved behavior:** Required by the current PRD and active decisions. Where the old prototype differs, follow the current contract.
- **Historical observation:** Previously recorded Task 1 preview observations; not newly inspected or verified for this revision.
- **Implementation guidance:** Flutter-native ways to realize the approved behavior. Exact widget choices, wording, spacing and layout may be reviewed within a feature; they do not add requirements.
- **Unverified:** Details not established by the prior evidence or current contract. Do not invent exact Figma tokens, screenshots, assets or visual acceptance results.

The shell now shows Home, Transactions, Categories and Settings. The violet Material 3 Add Transaction action on Home and Transactions opens a named form. Home retains its earlier Hive expense list and refreshes its SQLite Cash card after a successful add, edit or deletion. The legacy Dashboard is outside the tab bar. Charts and reactive summaries remain planned.

## 2. Navigation and screen inventory

The approved bottom navigation is **Home | Transactions | Categories | Settings** (FR-41, ADR-025). Dashboard is integrated into Home; the separate Dashboard tab is removed. Keep an accessible Add Transaction action. Transaction Details is the entry point for Edit and Delete. Retain GetX named navigation and existing reusable shell/components where suitable; consult the actual routes during implementation. The following diagram describes screen roles, not exact route names or visual placement.

```mermaid
flowchart TD
    W[Welcome / opening balance] -->|Initialization succeeds| S[Main shell]
    S --> H[Home]
    S --> T[Transactions]
    S --> C[Categories]
    S --> P[Settings]
    H --> A[Add Transaction]
    T --> D[Transaction Details]
    D --> E[Edit Transaction]
    D --> X[Delete confirmation]
```

| Screen | Approved content and actions | References |
| --- | --- | --- |
| Welcome / opening balance | Existing introduction, first-use USD opening balance and explicit confirmation; retry on failed initialization | FR-32, FR-36–37; C-02, C-05 |
| Home | Prominent current Cash balance, current-month income, expenses and net, Add Transaction; both charts during final reporting | FR-14–17, FR-38, FR-41; ADR-025, C-06 |
| Transactions | Unified chronological history, local-day groups, separate filtered daily income and expense totals, type/category/date filters, Details navigation | FR-08–13, FR-40; ADR-025, C-08 |
| Categories | Separate income and expense management, protected defaults, create a custom category, rename an active custom category, deactivate and reactivate | FR-18–22, FR-42, FR-44; ADR-017, ADR-019 |
| Settings | Light/dark preference, USD/LBP reporting currency, manual exchange rate; offline persistence and recoverable failures | FR-23–27, FR-43; ADR-023/024 |
| Transaction Details | Selected movement type, amount, category, date, optional note, Edit/Delete; missing-record/error states | FR-02–03, FR-33–35 |
| Shared Add/Edit Transaction | Type, USD amount, matching category, date, optional note; inline validation, save/cancel, projected balance warning when needed | FR-01–07, FR-39; ADR-020–022 |

No Bank account screens, transfers, login, opening-balance correction, planned transactions or advanced reporting are introduced.

## 3. Welcome and first-use Cash initialization

Retain the existing Welcome intent and privacy/offline messaging. Integrate an opening-balance input, labeled USD, prefilled with $0.00. Accept zero or positive values up to $999,999,999.99, at most two fractional digits. Reject invalid or over-precision values instead of silently rounding. Require explicit confirmation, including when the user leaves zero unchanged.

- First Task 2 use: Welcome → enter/confirm opening balance → persist initialized Cash and onboarding completion together → Home only after success.
- If initialization fails, stay in the flow, retain the input, show a recoverable error and allow retry.
- On subsequent launches use the saved SQLite account and skip completed onboarding; never recreate or reset its opening balance. Legacy Hive completion does not bypass missing SQLite initialization. Existing Hive test records are not imported (C-05); no automatic deletion is required.
- Opening balance is not an income transaction, not a history row and not part of monthly income or net.
- A zero opening balance is valid and does not prevent Add Transaction. No income, top-up or debt entry is required before recording the first expense. Apply the soft warning described in §6 when needed.

Phase 3 retains the violet Welcome illustration and layout. The **Cash opening balance (USD)** field sits above **Confirm opening balance**. Validation appears below the field. During save the button is disabled and shows progress. A failed save displays a retry message and keeps the amount. Startup open, read or inconsistent-data failures show a separate **Retry** screen before Welcome or Home.

## 4. Home dashboard and reporting

### 4.1 Core financial presentation

Show current Cash balance prominently at the top. Show current-local-calendar-month income, expenses and net separately. Current balance includes the opening balance and all recorded movements; monthly net is monthly income minus monthly expenses and excludes opening balance. Use the selected reporting currency for read-only amounts (see §8). Display negative balances accurately; do not clamp to zero or hide them. Valid empty aggregates are zero, not loading or storage errors.

The implemented demonstration increment is a simple top-of-Home Cash card showing the current balance, lifetime income and lifetime expenses in USD. It loads when Home initializes and refreshes after a successful add, edit, deletion or manual retry, distinguishes loading, missing Cash and repository failure, and offers retry for a failed read. It uses the repository-backed lifetime totals and shared balance formula; it does not combine the Hive expense history with Drift data or claim live synchronization. The remaining monthly summaries and charts described here are still planned.

Keep Add Transaction accessible without obscuring content or bottom navigation. Successful transaction writes update history and Home via the approved reactive architecture. History filters do not alter Home summaries. Month-dependent data follows the current local calendar month, including changes of month (FR-17). No independent manual balance edit is provided.

### 4.2 Final reporting phase

Both approved charts are required, but implement them only after core transaction operations and financial calculations have been verified (FR-15, ADR-025, C-06):

1. Income-versus-expense comparison for the current local calendar month, using the authoritative monthly aggregates.
2. Retained expense-category pie chart for that month, using expense sums grouped by category identity; include historical spending in inactive categories.

Use the selected reporting currency for amounts/labels. Both charts are independent of history filters. Show an appropriate empty state when the corresponding chart has no applicable transactions; do not render an empty or misleading breakdown. Chart labels/amounts derive from exact financial values. Exact comparison chart geometry, legend placement, chart order, styling and interaction are not approved specifications; review these during the reporting feature. No new report or filter scope is authorized.

## 5. Transactions history and Details

**Implemented increment.** Transactions and Categories share the same rounded Material tabs. All, Income and Expense support taps and horizontal swipes. Transactions displays a separate tappable card for each row with the linked icon and name, optional note and trailing signed USD amount. The filter button opens a draft with category chips and optional start and end days. Clear deselects all categories and resets both dates in the open dialog. Cancel discards the draft. Apply commits valid selections and closes the dialog. Changing type keeps the dates and removes incompatible category IDs. Inactive choices appear when linked to historical rows. Totals include only the visible records. Loading, retry, first-use empty and filtered-empty states are available.

### 5.1 History

- Display income and expense movements together, sorted newest first by transaction date, grouped by local calendar day (e.g., Today, Yesterday or date).
- Retain the useful Task 1 row pattern: category icon and label, note/title where applicable, date and formatted amount, tappable access to Details. Income uses a plus sign and green styling; expense uses a minus sign and red styling. Keep the sign readable independently of color.
- All shows separate colored daily income and expense totals below the date. Income and Expense each show one neutral amount beside the date, without a repeated type label or an opposite-type zero. Individual tiles retain the signed green income and red expense amounts in every tab. Calculate the totals from the rows matching all applied filters. These totals do not include opening balance. Amounts use the selected reporting currency; convert the authoritative daily sum, not rounded row displays.
- Example (USD, illustrative): a day with $500 income and $450 expenses shows separate +$500.00 and −$450.00 daily totals. The Income tab shows $500.00 beside the date. The Expense tab shows $450.00 in the same position. Home summaries remain unchanged.

### 5.2 Filters and state

Support All / Income / Expense, one or more categories and an inclusive start/end date range. Combine filters and respect selected type for available category filters. Include inactive categories with historical transactions. Retain the useful existing Apply/Clear interactions where appropriate; filtering does not modify records. The category filter is not the same as the active-only Add/Edit assignment selector. Exact filter control layout and handling of temporary selections are implementation details, not new filter types.

| State | Required behavior |
| --- | --- |
| No transactions exist | Distinct first-time empty state with hint to add the first transaction |
| Transactions exist but filters match none | Distinct filtered-empty state; allow the user to change/clear filters |
| Loading | Represent pending data, not a misleading zero or empty result |
| Read failure | Show explicit error and appropriate retry; distinguish from no data |
| Data available | Render grouped rows and relevant daily totals; support Details navigation |

Use lazy rendering for long lists and targeted reactive rebuilds as in ARCHITECTURE.md. Exact empty/loading artwork and error copy are unverified.

### 5.3 Transaction Details

**Implemented increment.** A tile opens Details by transaction ID. The view follows the same watched rows and category labels as history, independently of the current filters. It shows the signed USD amount, type, category, local date and full optional note. A missing ID offers a return to Transactions. Read failures offer retry. Edit opens the shared form and returns to the updated Details on success. Delete requires explicit approval and returns to the existing filtered history on success. A failed deletion keeps Details available for retry.

Selecting a row opens Details for that transaction ID. Show type, amount in selected reporting currency, category label/icon, date, optional note and Edit/Delete actions. Preserve historical category information even if inactive. Edit opens the prefilled shared form; Delete requires confirmation (and projected balance warning when required). After successful deletion return to the appropriate transaction history and update summaries. Successful mutations receive feedback; failed mutations retain the current recoverable state.

Distinguish not-found (return to Transactions) from persistence/read failure (appropriate retry). Do not display stale record data as a successful read or permit actions as though a missing record exists. The original prototype's expense action dialog is not the target flow. Task 2 Details layout is not visually verified.

## 6. Shared Add/Edit Transaction form and confirmations

**Implemented increment.** Add defaults to Expense and today. Edit prefills the original values and allows the original inactive category to be retained. Changing type clears the category. New assignments require active compatible categories. The form accepts a USD amount, a date through today and a 200-character note. The warning shows current and projected Cash in USD. Each changed preview needs fresh approval. Cancel keeps the draft, and storage failure allows correction and retry. A successful add opens Transactions with a success message. Edit and Delete use the same approval flow as Add. Deletion shows the transaction and the projected Cash balance even when no deficit warning applies.

| Field | Approved input behavior |
| --- | --- |
| Type | Income or Expense; editable on existing transaction |
| Amount | Explicitly USD in every reporting mode; positive, exact cents, maximum $999,999,999.99; up to two fractional digits; reject malformed, zero, negative, non-finite, unsupported or over-precision amounts |
| Category | Required; active category of matching type for a new assignment; see inactive exception below |
| Date | Default today for creation; prefill original date for editing; native date selection allows today/past only; reject future dates at save |
| Note | Optional; up to 200 characters; retain useful note counter |
| Account | Default Cash automatically associated; no account selector required in Cash-only Task 2 |

Use clear labels, native Flutter form controls and inline validation messages. A form validator provides immediate field feedback; controller/application validation still enforces all financial and relationship rules before persistence. Use appropriate local widget state or GetX observables and targeted Obx; GetBuilder is not mandatory. Keep Save/Cancel/back interactions and prevent duplicate submissions during an outstanding save as described in ARCHITECTURE.md. Exact field ordering and default transaction type have not been prescribed by the active contract; use the approved required fields without treating an illustrative layout as a new rule.

**Editing:** Prefill amount in original USD cents, type, category, date and note; preserve ID and Cash account. If type changes, clear the incompatible category selection and require an active category matching the new type. An existing transaction may keep its original inactive category when edited without reactivating it. A new category assignment must be active and compatible. Do not show the existing inactive category as a general option for new transactions.

**Save flow:** Validate → calculate projected balance → show warning if required → explicit confirmation where required → persist → success feedback and updated state. Cancellation does not write anything. Failed persistence retains the form values and allows retry. Return behavior follows the PRD and existing route context; no new mandatory route path is introduced.

### 6.1 Insufficient balance warning (FR-39, ADR-021)

Use `Get.dialog` for the approved soft warning. Show it when an otherwise valid add, edit or delete would result in a negative balance **and** a balance lower than the current balance. Explain the financial consequence and give Cancel and an explicit continue/confirm action. Use the selected reporting currency for any read-only amount shown. Do not disable or block confirmation just because the result is negative. If balance is unchanged or improves, no deficit warning is required, even if it remains negative. Ordinary deletion still requires explicit confirmation. Exact combined/separate dialog arrangement and wording are not fixed.

Illustrative USD scenario (required behavior, not a fixed visual design):

| Action | Expected result |
| --- | --- |
| Confirm zero opening balance | Cash balance $0.00; no normal history transaction |
| Enter a first $50 expense | Warning explains projected balance −$50.00 |
| Cancel | No expense saved; balance remains $0.00 |
| Confirm instead | One expense is saved; balance −$50.00 |
| Later add $200 income | Balance $150.00; no deficit warning for improvement; opening remains $0.00 |

Illustrative warning wording: “Saving this transaction will result in a negative balance. Do you want to continue?” The exact copy is not an approved Figma specification. The important requirement is informed confirmation without a hard funds restriction.

## 7. Category management

Separate Income and Expense categories in the UI. Keep category names, icons, and protected default indicators. Retain stable default expense identities and add the required income defaults through the approved persistence layer. Use stored category IDs, not a second UI-only list.

| Type | Required defaults |
| --- | --- |
| Expense | Food, Transport, Bills, Shopping |
| Income | Salary, Freelance, Sales, Gift, Other |

Custom creation collects name, icon and type. Require a non-empty trimmed name up to 30 characters. Enforce case-insensitive uniqueness within type across active and inactive categories; the same name may exist in different types. Default categories are protected from rename and deactivation. A custom category deletion action is soft deactivation: it removes availability for new assignments but does not remove the historical record, affect balances or force reassignment. Any UI wording should accurately convey this behavior. No physical delete or mandatory bulk-reassignment dialog.

When the user adds a category with a normalized name/type matching an inactive record, reactivate that record and preserve its original ID, name and icon; a newly supplied icon does not replace the original. Reject an active duplicate. Make successful restoration and errors clear; do not imply a duplicate was created or an icon changed. Preserve existing inactive category labels/icons in history, Details and category filters with historical records. An existing transaction may retain its inactive category as specified in §6.

Offer a Rename action for active custom categories. Prefill the current name and reuse the creation rules for trimmed length and same-type duplicates across active and inactive categories. Show validation feedback and keep the entered name available for retry if the write fails. Keep the previous name visible in the category list until persistence succeeds, then show success feedback and the new linked label in history, Details, filters and reports. Renaming changes the name field. Use Edit Transaction to change an assigned category or transaction type. Category icon and type editing remain deferred.

A specific management-list layout for inactive records or additional restore controls is not required by the approved add-to-reactivate flow. Do not introduce a separate archive-management feature.

## 8. Settings and display currency

Retain Light/Dark theme choices and existing Material theme ownership. The default is Light with USD display. Persist a valid preference before applying it; if persistence fails, keep the previous valid preference and show retryable feedback. Load saved preferences on future SQLite launches.

| Setting | Required behavior |
| --- | --- |
| Reporting currency | USD or LBP only; initial USD; no EUR/GBP options in Task 2 |
| Manual exchange rate | User-defined LBP per 1 USD, positive and finite, exact fixed precision, up to two fractional digits; reject invalid, over-precision or unsupported values |
| No configured valid rate | Request configuration before enabling LBP; retain USD until a valid selection is persisted |
| Rate update | Persist valid rate; refresh LBP display; do not rewrite stored financial records |
| USD read-only amount | Exactly two fractional digits |
| LBP read-only amount | Nearest whole LBP; half ties away from zero; convert directly from authoritative USD cents |

Always label opening and transaction input as USD. Display currency is not input/storage currency. Apply formatting consistently to Home balance, monthly totals/net, history rows and daily totals, Details, any monetary warning values and both charts when delivered. Do not convert stored amounts, sum rounded display rows to obtain authoritative totals, or assume a market rate. Historical LBP equivalents reflect the current manually configured rate. No live API, automated Sayrafa, historical rate snapshot or additional accounting currencies.

Example from the approved financial contract: $10.50 (1,050 cents) at an illustrative 89,500.50 LBP/USD displays 939,755 LBP (exact equivalent 939,755.25); the stored value is unchanged. Example rate is not a default or market rate. Exact labels and exchange-rate field arrangement remain UI implementation details.

## 9. Historical visual evidence and Flutter translation

The original Task 1 design recorded screenshots for Welcome and Home and accessible preview observations for Dashboard, Categories, Settings, forms and dialogs. No new inspection of the preview was performed. Prior sample values, dates and old prototype controls are not requirements or seed data. The old four-tab layout, symbol-only currency, future-date confirmation, expense action dialog and category reassignment are superseded as applicable by the active contract.

| Visual area | Historical evidence to retain as direction | Unverified / not prescribed |
| --- | --- | --- |
| Color | Purple primary accents, light lavender/off-white surfaces, dark primary text, gray metadata, softly tinted category icons | Exact hex values, semantic tokens, contrast measurements, dark palette |
| Typography | Large light-weight Welcome headline, strong screen/row titles, small uppercase accent eyebrow, quieter supporting text | Exact font family, weights, sizes, line heights |
| Layout | Portrait single column, generous spacing, rounded cards/dialogs, date headers, bottom navigation, prominent rounded primary action | Exact gaps, radii, borders, shadows, dimensions and animations |
| Icons | Simple line-style navigation and category symbols, category-specific tinted tiles; prior category creation icon choices | Exact new icon assets or income icon assignments |
| Forms | Labelled fields, category choices, date selection, note counter and inline required-field errors | New form geometry, exact wording, focus/keyboard behavior |
| Charts | Prior accessible contents showed monthly total and spending distribution | New comparison chart design, rendered geometry/legend, visual parity |

Keep the existing violet Material 3 theme, semantic ColorScheme usage, category icon renderer, reusable controls and native navigation where appropriate; no new custom font or unverified styling tokens. Translate the approved intent into Flutter rather than porting browser/React/CSS components. Use signs alongside income/expense colors; check readability in both theme modes. These are implementation guidelines supporting the existing requirements, not newly approved visual measurements.

## 10. Responsive behavior and feedback

Retain the 320–430px usability target (NFR-03) and English user-facing text (NFR-04). Provide clear inline validation (NFR-05). Apply the existing Flutter guidance: safe areas and keyboard insets; independently scrollable tab content where needed; flexible rows/wrapping for long notes, names and large amounts; reachable primary actions; no clipped controls at narrow widths. Avoid obscuring history or final form fields with bottom actions. Check text scaling, adequate tap targets, dark/light readability and dialog usability with the keyboard open. Use existing native widgets where suitable; exact responsive breakpoints beyond the stated target are not prescribed.

For all write operations (initialization, transaction CRUD, category lifecycle, settings): preserve user input/state on failure, show a clear retryable error, do not show success or navigate as though persistence succeeded. Apply confirmed preference changes only after successful persistence. Use loading/empty/not-found/error states appropriately; a valid zero or negative balance is not an error. Controller/domain and repository responsibilities remain defined in ARCHITECTURE.md, not duplicated in the UI.

## 11. Requirements traceability

| PRD reference | Design section | Decision reference |
| --- | --- | --- |
| FR-01–07, FR-39 | §6 shared form, confirmation | ADR-018, 019, 020, 021, 022; C-03 |
| FR-08–13, FR-40 | §5 history and filters | ADR-019, 025; C-08 |
| FR-14–17, FR-38, FR-41 | §2, §4 Home, navigation and charts | ADR-025, 028, 030; C-06 |
| FR-18–22, FR-42, FR-44 | §7 categories; §5–6 selection | ADR-017, 019, 027; C-07 |
| FR-23–27, FR-43 | §8 settings and display | ADR-023, 024; C-04; retained ADR-013/016 rules |
| FR-28–31 | §1, §3, §10 offline, lifecycle and feedback | ADR-026–029; C-05; architecture authority |
| FR-32, FR-36–37 | §3 first use and Cash | ADR-021, 027; C-02, C-05 |
| FR-33–35 | §5.3, §6, §10 Details and failures | ADR-020, 029, 032 |
| NFR-01–02, NFR-06–07 | §1, §5, §6, §10; architecture and QA | ADR-029–032; C-01 |
| NFR-03–05 | §6, §9–10 responsive forms and language | PRD; retained visual guidance |

## 12. Verification and implementation status

All Task 2 behavior above is approved target scope, not evidence of implemented screens or successful tests. The original Task 1 design recorded implementation and widget-test coverage but no final device or pixel-level Figma verification at that milestone. Do not treat the historical preview or widget tests as current Task 2 Android verification.

During feature verification, cover first-use $0 expense with cancel and confirm, relaunch and persisted Cash, history filters and separate daily totals, type-changing edits, delete/deficit confirmation, inactive category retention and restoration, active custom category renaming and failure recovery, exact USD/LBP display and failed writes. Verify both charts after the reporting phase. Check narrow and wide target widths, long values, keyboard/text scaling, light/dark and native device interaction. QA.md will hold the full acceptance plan and actual results, including integration tests and any remaining evidence gaps.

No exact Figma fidelity, physical device measurements, screenshots, successful Task 2 tests or completed implementation are claimed. Genuine screenshots and device verification must be captured as required by the PRD. Exact widget composition, visual labels, comparison chart presentation and implementation paths may be reviewed within their respective approved milestones; they are not reopened business decisions.
