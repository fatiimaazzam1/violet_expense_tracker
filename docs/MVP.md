# Violet Expense Tracker — MVP and Implementation Roadmap

**Target:** Task 2, PRD v2.0.0\
**Task 2 status:** Phases 1 and 2 are verified locally and in GitHub Actions. Phase 3 is implemented and pending verification. The FR-38 Cash Balance Card is implemented and locally verified as an early, limited Phase 8 increment; the remaining Phase 8 scope and later phases remain planned.

## 1. Scope and authority

The approved product scope is defined in [PRD.md](PRD.md), including its §9 MVP scope and deferred features. [DECISIONS.md](DECISIONS.md) is the active engineering decision register (BD-01–BD-09, AD-01–AD-07 and C-01–C-08). [ARCHITECTURE.md](ARCHITECTURE.md) and [DESIGN.md](DESIGN.md) define the approved technical target and interactions. This document tracks implementation order, dependencies and evidence; it neither replaces nor expands those contracts. Earlier committed revisions are historical only.

Task 2 extends the offline Flutter/GetX expense tracker into a Cash-only income and expense tracker using Drift/SQLite, repositories, integer USD cents and USD/LBP reporting. Both approved charts are in scope and scheduled after core functionality. No Hive-to-SQLite migration is required: existing records are development test data. Do not automatically delete old Hive files. Future SQLite schema upgrades must protect real user data.

## 2. Task 2 — implementation roadmap

This roadmap follows ARCHITECTURE.md §12 and records milestone gates and current status. Milestones may be subdivided into reviewable feature increments; changes to sequencing that affect dependencies or scope require owner review. Requirement references may overlap because business logic, persistence and UI are completed in different phases.

| Phase | Scope and deliverable | Depends on | Main references | Status |
| --- | --- | --- | --- | --- |
| 1 — Domain and money foundation | Unified Transaction, typed Category, Account and relevant settings/domain contracts; exact USD cents parsing, formatting, range and financial-effect helpers. | Baseline review | FR-01–FR-07, FR-28, FR-36–FR-39; ADR-018, ADR-020–ADR-021, ADR-027–ADR-028 | Verified ([QA §5](QA.md#5-task-2-verification-record)) |
| 2 — Drift and repository foundation | Compatible dependencies/code generation, versioned four-table schema, constraints, default seeding, DAOs/repository implementations, one database connection and dependency wiring foundation. Provide the Cash lifetime income/expense SQL aggregate and one-time repository access. Select indexes from actual queries. No Hive import. | 1 | FR-07, FR-18, FR-22, FR-28–FR-31, FR-38–FR-39; ADR-026–ADR-031, C-05 | Verified ([QA §5](QA.md#5-task-2-verification-record)) |
| 3 — Cash and onboarding | Welcome, prefilled USD opening balance, atomic Cash/onboarding completion, startup and retry behavior; reuse persisted account. | 1–2 | FR-29–FR-32, FR-35–FR-37; ADR-027, C-02, C-05 | Implemented — verification pending (owner review and CI, [QA §5](QA.md#5-task-2-verification-record)) |
| 4 — Typed categories | Income/expense defaults and management, active matching categories, protected defaults, active custom category renaming, deactivation, preserved references and reactivation. | 1–2 | FR-10, FR-18–FR-22, FR-42, FR-44; ADR-017, ADR-019, C-07 | Planned |
| 5 — Unified transaction CRUD | Add/Details/Edit/Delete, stable ID, type changes, field validation, projected balance warning, confirmed writes and recovery. Read a fresh persisted Cash balance with the Phase 2 one-time aggregate and the opening balance to calculate projections. Revalidate relevant persisted state before committing a confirmed mutation. Includes first expense at zero balance. | 1–4 | FR-01–FR-07, FR-33–FR-35, FR-39; ADR-020–ADR-022, ADR-028 | Shared Add/Edit form, Details and confirmed Delete implemented. Milestone verification pending ([QA §5](QA.md#5-task-2-verification-record)). |
| 6 — Reactive financial summaries | Reuse the Phase 2 lifetime SQL aggregation logic for watched summaries. Add current-month aggregation, Dart balance/net formulas, streams, GetX observables and month rollover. | 2–5 | FR-14, FR-16–FR-17, FR-38; ADR-028–ADR-031 | Planned |
| 7 — Currency and settings | Persisted theme, USD/LBP preference, manual exact rate and rounding; shared conversion for read-only amounts. Inputs remain USD. | 1–2, 6 | FR-23–FR-27, FR-43; ADR-018, ADR-023–ADR-024, C-04 | Planned |
| 8 — Home, Transactions and navigation | Complete integrated Home summaries, history, filters, daily totals, Details/forms and four-tab shell. Verify all preceding workflows together; finish SQLite cutover. | 3–7 | FR-08–FR-14, FR-17, FR-33–FR-35, FR-38, FR-40–FR-41; ADR-025, C-08 | Four-tab shell, local-day history, tab-specific filtered daily totals, type, category and inclusive date filters, and Details with Edit and Delete implemented. Home integration and SQLite cutover pending. |
| 9 — Charts and reporting | Required current-month income/expense comparison and retained expense-category pie chart; correct totals, currency and empty states. | Core phases 1–8 implemented and verified | FR-15–FR-16; ADR-025, C-06 | Planned |
| 10 — Final QA and delivery | Critical Flutter integration tests, manual Android checks, performance and final regression/CI verification, genuine screenshots and requested delivery artifacts. | 1–9 | NFR-01–NFR-07, PRD §8; ADR-032 | Planned |

**Phase 8 UI increment.** Home, Transactions, Categories and Settings share the main shell. Home refreshes its one-time Cash read after a successful add, edit or deletion. Its Hive list shows earlier expenses separately. Watched summaries, charts and full milestone verification remain pending.

### Phase completion gates

| Phase | Minimum evidence before marking Verified |
| --- | --- |
| 1 | Unit tests for exact cents, positive transactions, non-negative opening balance, approved $999,999,999.99 individual limit, precision and checked arithmetic. |
| 2 | Real isolated Drift/SQLite tests for schema, foreign keys including category/type compatibility, uniqueness, persistence, idempotent defaults and relevant atomicity. Verify the one-time Cash lifetime income/expense SQL aggregate through the repository, including empty results and overflow handling. Run generated code/analyze checks. Evaluate indexes when the relevant queries exist. |
| 3 | Zero and positive opening accepted, negative opening rejected; initialization and completion persist atomically; failure retries without duplication/reset; legacy Hive flag does not skip SQLite onboarding. |
| 4 | Typed selection, default protection, normalized uniqueness across active/inactive categories, unchanged historical references and restoration of original ID/name/icon; inactive assignment rules exercised with fixtures and verified with CRUD in phase 5. Verify active custom renaming, invalid and duplicate names, protected default and inactive records, stable references and attributes, updated labels, unchanged balances and amounts, restart persistence and failure recovery (QA-30). Recheck linked labels in the history/filter and reporting phases as those views become available. |
| 5 | CRUD tests across income/expense; edit preserves ID, type switch requires compatible category; date/note/amount validation; fresh persisted balance and revalidation before a confirmed write; projected warning only for negative and worsening balance; cancellation no write; ordinary deletion confirmation; failures retain input. With opening $0, confirm $50 expense → balance −$50; cancel instead → unchanged; later $200 income → $150. |
| 6 | Watched summaries reuse the Phase 2 lifetime aggregation logic. Verify empty/zero aggregates, monthly net excluding opening balance, lifetime balance, reactive updates after mutations, month rollover and stream lifecycle. History filters cannot affect Home totals (verify again in phase 8). |
| 7 | Positive exact manual rate with up to two fractional digits; whole-LBP rounding with ties away from zero and overflow checks; if no valid rate, prompt for configuration before enabling LBP; restart persistence, failure recovery and no rewriting of USD amounts. |
| 8 | Widget and applicable database/controller regression tests for all four tabs, grouped newest-first history, combined filters and separate filtered daily income/expense totals; independent Home totals, Details-first flow, loading/empty/error states, consistent currency presentation and offline operation. Verify active runtime uses SQLite through repository boundaries, not legacy Hive paths. |
| 9 | Both charts use the current local month and selected display currency; pie chart retains historical inactive categories with applicable expenses; no history-filter influence; appropriate chart empty states. |
| 10 | PRD §8 acceptance evidence, full applicable regression suite and green delivery CI on develop, critical integration journeys with isolated data, manual Android verification, measured startup/save targets, responsive checks, at least three genuine screenshots and verified requested artifacts. Separate emulator CI job only after configuration and verification; record any remaining gaps rather than claiming success. |

Detailed test cases and actual results belong in QA.md. Passing a subset of tests does not complete a phase or the entire MVP. If a milestone's final end-to-end verification depends on a later milestone, record the pending cross-feature check explicitly.

### Incremental cutover rule

Keep intermediate changes buildable and testable wherever practical. Before each change, inspect actual source, tests and Git status. Introduce new components and tests in dependency order; plan runtime wiring and removal/replacement of obsolete paths in coherent increments. Do not break a working Task 1 path simply to mark an infrastructure phase complete. Temporary coexistence of legacy and new code during the transition is not a permanent dual-storage design, and must not introduce dual writes or Hive data import. Do not claim a feature is available through the UI until its actual wiring and required checks are complete. Report any unavoidable intermediate limitation before proceeding.

## 3. Feature workflow and progress tracking

For each approved feature or milestone:

1. Read AGENTS.md and the applicable active PRD, decision, architecture, design, MVP and QA sections; inspect relevant code/tests and Git status.
2. Present a scoped implementation plan with affected files, dependencies, data flow, tests, risks and documentation changes. Obtain owner approval before implementation; report conflicts instead of choosing new requirements.
3. Implement only the approved scope; preserve unrelated changes. Add or adapt relevant tests without weakening coverage of required behavior.
4. Run applicable focused and regression checks. Explain the implemented code, data flow, trade-offs, actual results and outstanding verification to the owner.
5. Update only affected documentation according to §4. Present the diff and obtain owner review. Commit/push only with explicit authorization; record CI outcome for the resulting commit when available.

Use these progress labels: **Planned** (not started), **In progress**, **Implemented — verification pending**, **Verified** (applicable milestone gates met with evidence), **Blocked** (state the reason). Do not mark a phase Verified merely because code was generated or local tests ran. Note any pending CI, device, performance or cross-feature verification separately. Delivery readiness requires the PRD acceptance criteria, not merely all phase rows marked implemented.

When recording progress, include phase/feature, actual status, relevant changed files or code references, QA evidence reference, and remaining limitations/dependencies. Record commit/CI references only when available.

Phase 1 models and money rules live in `lib/domain/models/` and `lib/domain/money/`, with corresponding tests under `test/domain/`. See [QA.md §5](QA.md#5-task-2-verification-record) for evidence and [REVIEW.md](REVIEW.md) for remaining cross-phase verification. FR-44 has its domain representation in Phase 1 and its operation and verification in Phase 4.

Phase 2 adds `lib/database/`, `lib/repositories/`, `DriftRepositoryBinding` and the v1 schema export. Phase 3 wires `main.dart`, the account repository and Welcome to SQLite for Cash setup. The existing expense shell and preferences continue to use Hive during the staged cutover. Android restart and cross-feature checks remain scheduled for later phases.

## 4. Documentation maintenance rules for Codex

Update documentation in the same reviewed feature change when its content is affected. Keep the authoritative contract separate from implementation evidence; do not duplicate the PRD or ADR bodies in status reports. AGENTS.md should carry this rule into every future feature session.

| File | When to update | What to record |
| --- | --- | --- |
| PRD.md | Only when the owner explicitly approves a requirement change | Revised requirement, traceability and impact; never silently change scope to match code. |
| DECISIONS.md | Only for an owner-approved decision/clarification or evidence-backed implementation-status update | Preserve decision rationale and IDs; link successors if a decision changes; distinguish acceptance from implementation. |
| ARCHITECTURE.md | When implemented models, storage, queries, interfaces, DI, data flows or other documented technical structure change | Actual implementation and remaining target work; mark examples as such and report deviations for approval. |
| DESIGN.md | When implemented screens, interactions or visual-verification evidence change | Actual behavior and observed verification; no invented design tokens/screenshots or fidelity claims. |
| MVP.md | After each milestone/feature review and when its verification status changes | Progress, actual completion evidence reference and remaining dependencies/limitations. |
| QA.md | After relevant checks are run, including failures and later CI | Actual commands, outcomes, test counts where available, environment and unverified checks; keep test plan separate from results. |
| REVIEW.md | At Task 2 implementation/readiness review; record interim findings only if relevant | Actual findings, defects, limitations and readiness evidence. Keep prior review evidence in Git; record only current Task 2 findings. |
| README.md | When runtime setup, dependencies, user-visible functionality, limitations or delivery evidence materially change | Accurate current setup and capabilities; keep planned features labeled, add only genuine verified screenshots/artifacts. |
| AGENTS.md | When authoritative references or implementation conventions/workflow change | Concise current instructions, with owner approval for contract changes. |
| POC.md (optional) | Only when a genuine relevant technical experiment is conducted | Actual experiment, method, result and limitations; not hypothetical work or routine production verification. |

If no document is affected beyond progress and QA evidence, say so. Never fabricate command results, CI success, Android verification, performance measurements or mentor approvals. Do not overwrite historical results with planned checks. Report discrepancies between docs and code instead of quietly changing approved behavior.

## 5. Excluded scope and delivery limitations

Follow PRD §9: Bank accounts/transfers, future-dated transactions, advanced reports beyond the two approved charts, opening-balance adjustments/debt model/audit history, native LBP entry or multi-currency accounting, historical/live exchange rates including Sayrafa, category icon/type editing, hard deletion and bulk reassignment, CSV/PDF export, budgets, notifications, multilingual support, cloud sync and login accounts remain outside Task 2. No Hive-to-SQLite migration or destructive cleanup is included.

Automated tests do not establish device usability, genuine presentation screenshots, physical-device performance or exact Figma parity. Record actual evidence in QA.md and final readiness in REVIEW.md. Task 2 delivery verification remains pending. Check the roadmap and transition constraints against the actual repository before authorizing each subsequent phase.
