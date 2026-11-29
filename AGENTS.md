# Agent Guide — Violet Expense Tracker

## 1. Authority and current state

The active contract is Task 2. Read `docs/PRD.md` v2.0.0 and `docs/DECISIONS.md` (BD-01–09, AD-01–07, C-01–08; ADR-017–032) first. `docs/ARCHITECTURE.md` and `docs/DESIGN.md` describe the target; `docs/MVP.md` defines milestone scope and progress; `docs/QA.md` defines verification; `docs/REVIEW.md` records readiness. Git history and optional `docs/POC.md` are evidence, not active requirements. Figma/MCP is not required for current implementation; a redesign is outside the approved scope. Do not treat previous Task 1 decisions or current legacy source as authority over the active contract.

The app currently runs through Flutter/GetX/Hive. Phase 1 is verified locally and in GitHub Actions. Phase 2's standalone Drift foundation passed local checks and its CI is pending. Consult MVP.md and QA.md for current evidence. Inspect `git status --short --branch`, relevant code, tests, dependencies and CI before work. If active documents conflict, report the exact conflict and affected references; do not independently change behavior. The owner approves engineering decisions and feature scope.

## 2. Engineering guardrails

- Follow the active PRD and decisions; preserve applicable existing functionality. No new feature, architectural deviation, dependency outside the approved plan or unnecessary refactoring without owner approval.
- Use the approved Drift/SQLite repository architecture, one initialized connection, GetX Bindings, Rx and targeted Obx. Controllers depend on repository contracts, not storage APIs. GetBuilder is not mandatory; native forms and local state are appropriate for local interactions. Use watch/get selectively and manage subscriptions.
- Use the approved four-entity schema, constraints, stable identities and exact USD cents. Derive totals; use SQL aggregation and Dart formulas. Respect approved bounds, rate precision, rounding and checked arithmetic in the active documents.
- No Hive-to-SQLite migration: existing data is development test data. Initialize fresh SQLite; do not automatically erase legacy files. Preserve real data during future SQLite schema upgrades. Temporary transition code is not a permanent dual-storage design.
- Never block a valid expense solely because available funds are insufficient. First use can start at $0; a confirmed expense can produce a negative current balance. Follow the exact projected-balance rule in FR-39 and ADR-021. Do not persist before confirmation.
- Preserve transaction IDs on edit; respect matching category type, soft deletion, inactive historical references and original identity/name/icon on reactivation. No bulk reassignment workflow. Respect the approved current/past date policy.
- Allow renaming active custom categories under FR-44. Protect default categories from rename and deactivation, and preserve the category ID, type, icon, active status and transaction references when the name changes.
- USD is the only input/storage currency. LBP is display-only via the approved manual exact rate; no market-rate assumption or financial record rewrite. Keep Home totals independent of history filters. Both charts are required but scheduled after core verification.
- Reuse the existing visual identity and useful Flutter components. Do not invent Figma tokens, screenshots or exact visual fidelity. Keep the application offline. No deferred Bank/transfer, scheduled transaction, debt/adjustment, category icon/type editing, automated rate or other out-of-scope feature.

### Code quality principles

- Apply SOLID, DRY, KISS and YAGNI pragmatically. Avoid unnecessary abstractions and premature optimization.
- Prefer readable, strongly typed, focused and testable code; follow existing Dart, Flutter and repository conventions.
- Reuse appropriate existing components without preserving superseded behavior.
- Maintain separation of concerns and a single source of truth for business rules and financial state.
- Evaluate meaningful technical choices in terms of correctness, maintainability, scalability, performance and implementation complexity.
- Justify new dependencies and abstractions before introducing them.
- Do not silence analyzer warnings, conceal errors or weaken tests merely to make verification pass.

## 3. Feature-by-feature workflow

1. At the start of a new feature session, read applicable active docs and inspect the actual checkout. Do not begin implementation during a read-only comprehension check.
2. Present a scoped plan: requirement/ADR IDs, proposed files, responsibilities, data flow, dependencies, alternatives/trade-offs where meaningful, tests, risks and documentation impact. Identify genuine conflicts; ordinary technical implementation choices must respect the contract. Wait for explicit implementation authorization.
3. Implement only the approved milestone/feature. Keep intermediate changes buildable/testable where practical; preserve unrelated user changes and avoid broad rewrites. Never silently expand scope or advance to the next milestone.
4. Explain the actual implementation so the owner can understand and maintain it: changed files, flow, relevant concepts, validation, error handling and trade-offs. Run focused tests and appropriate regression checks. Report actual command outcomes and gaps, not predicted success.
5. Update affected documentation in the reviewed feature change using `docs/MVP.md` §4. Present the code/documentation diff summary, evidence and remaining limitations for owner review. Do not mark Verified until applicable gates are satisfied.
6. Do not commit or push without explicit authorization. After an authorized push, observe and report the actual CI result when available. Do not reset, clean, force-push, checkout over user changes, delete data or overwrite unrelated files. Preserve LF normalization conventions.

### Owner learning and understanding

The owner must be able to understand, explain and maintain the implementation.

- Before implementation, explain the proposed approach, relevant concepts, responsibilities, data flow and meaningful trade-offs in clear, understandable language.
- After implementation, explain the actual code changes, important classes and methods, execution flow, validation, error handling and test coverage.
- Do not assume that generated code is understood or accepted merely because it compiles or passes tests.
- Keep explanations focused on the current feature.

### Session continuity

Treat repository documentation, source code, tests and Git history as the persistent project context.

At the beginning of each new feature session:

- Read AGENTS.md and the applicable active documentation.
- Inspect MVP.md and QA.md for actual implementation progress and verification evidence.
- Confirm that the required feature dependencies are satisfied.
- Inspect relevant existing code before proposing modifications.
- Do not assume that work discussed in another conversation was implemented or verified.

## 4. Documentation maintenance

Use the maintenance matrix in `docs/MVP.md` §4 as the detailed policy, subject to the active contract and the optional-document policy in this guide. Report stale references for correction rather than treating them as implementation prerequisites. Update MVP status and QA evidence after relevant work; update ARCHITECTURE and DESIGN when actual structure or interactions change, README when actual features/setup change, REVIEW when real findings or readiness change. PRD and decision content change only with owner approval; evidence-backed status updates must not alter accepted behavior. Update AGENTS only for approved workflow/convention changes. Update optional POC only when a genuine relevant technical experiment is conducted; do not invent evidence or recreate it as a mandatory deliverable. Figma/MCP work is not required in the current implementation workflow. No blanket rewriting of every document. Git preserves previous committed revisions; do not recreate historical active instructions. State planned vs implemented vs verified explicitly.

## 5. Testing and evidence

Follow `docs/QA.md` and milestone gates in `docs/MVP.md`. Use unit tests with fake repositories, real isolated Drift/SQLite tests, widget tests and relevant future schema-upgrade tests. During final QA use selective Flutter integration tests and manual Android verification. Retain the existing CI formatting, analysis, automated tests and coverage policy; add the separate emulator job only after it is configured and verified. Preserve required regression coverage and adapt obsolete assertions to the approved behavior. Do not claim test counts, green CI, device execution, performance, screenshots, release artifacts or mentor approval without evidence. A passing widget suite does not establish Android runtime readiness. Record actual outcomes in QA.md.

## 6. Failure handling and stop conditions

Investigate and correct ordinary implementation errors and failing tests within the approved feature scope. Report the root cause, correction and actual verification results.

Stop and request owner guidance when:

- Active requirements or approved decisions materially conflict.
- A correction requires changing an approved business rule, architecture or feature scope.
- A destructive or irreversible operation is required.
- A new dependency or architectural change outside the approved plan is necessary.
- Required verification remains blocked or unsuccessful after reasonable investigation.

Never weaken tests, conceal failures, bypass required checks or replace approved requirements with easier implementation behavior.

Do not claim feature verification or Task 2 completion until the applicable acceptance criteria, actual verification evidence and readiness review support it.
