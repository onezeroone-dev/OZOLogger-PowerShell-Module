# Plan

## Goal

OZOLogger is well understood by the agents, its confirmed bugs are fixed
without changing what dependent modules see, its comments and docs follow
the OZO house style, and it has a Pester suite that runs in pwsh 7 and
Windows PowerShell 5.1 without writing real events.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [x] **M1: Understand the project**: agents know the logging paths, the
  console behaviour and the dependents. Onboarding docs written 2026-12-04;
  dependents mapped in REVIEW-2026-12-07.md.
  Plan:
  [plans/ozologger-powershell-module-onboarding-plan-1.md](plans/ozologger-powershell-module-onboarding-plan-1.md)
- [x] **M2: Initial code review** (2026-12-07): Pshelly's findings in
  [REVIEW-2026-12-07.md](REVIEW-2026-12-07.md), agreed with the human (D3
  to D5) and fixed.
- [x] **M3: Comments and documentation pass with Commela** (2026-12-07):
  help, README (incl. "Where events go" and a privacy note), docs pages,
  SECURITY.md; Lawra checked the notices.
- [x] **M4: Automated test suite** (2026-12-07): Pester suite, 126 tests;
  Contesta: Green and sound
  ([TEST-AUDIT-2026-12-07.md](TEST-AUDIT-2026-12-07.md)).
- [x] **M5: Release 1.2.0**: merged (PR #6), GitHub release v1.2.0
  (2026-12-07); signed and published to the PowerShell Gallery by the human
  (`Find-Module` shows 1.2.0, published 2026-12-08).

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozologger-powershell-module-onboarding-plan-1.md` | Done 2026-12-07 | Onboarding plan written by Pshelly, 2026-12-04 |
