# Screen Control

Menu bar app that disables/enables displays and controls their brightness.
Glossary: CONTEXT.md. Requirements: docs/requirements.md. Decisions: docs/adr. Plan: docs/plan.md.

## Task workflow

Every task in docs/plan.md runs through the project agents, in order:
1. `tests` writes failing tests (or a manual check script for adapters/UI).
2. `code` makes them pass and self-reviews.
3. `bsa-audit` and `tech-audit` run in parallel; both must reply PASS.
4. Findings go back to the responsible agent. After 3 rounds without PASS, stop and ask the user.
5. Commit the audited task: message at most 64 chars, no co-author.

Stop for user review after each milestone. Never run anything that disables a display automatically; the user runs those checks.

## Architecture

Hexagonal. Swift package targets enforce direction:
- `DisplayKernel`: shared value types (DisplayID, DisplayKind, Resolution).
- `DisplayPower`, `Brightness`, `SafetyNet`: domain + inbound/outbound ports. Foundation only.
- `*Adapters` targets: implement outbound ports with Apple/private APIs.
- App and helper targets: driving adapters (SwiftUI, key tap, signals) and the composition root.

Rules: constructor injection wired by hand in the composition root; use cases are `@MainActor`, ports synchronous, only the DDC adapter works off the main actor; Swift 6 strict concurrency; app ↔ helper over XPC.

## Code rules

- No comment longer than one line. Self-explanatory code instead.
- Nesting at most 4 levels.
- Tests with Swift Testing.
