# Plan

## Goal

OZOLogger is well understood by the agents, its confirmed bugs are fixed
without changing what dependent modules see, its comments and docs follow
the OZO house style, and it has a Pester suite that runs in pwsh 7 and
Windows PowerShell 5.1 without writing real events.

## Milestones

Legend: `[x]` done · `[~]` in progress · `[ ]` pending · `[-]` dropped

- [~] **M1: Understand the project**: agents know the logging paths, the
  console behaviour and the dependents. Onboarding docs written 2026-12-04.
  Plan:
  [plans/ozologger-powershell-module-onboarding-plan-1.md](plans/ozologger-powershell-module-onboarding-plan-1.md)
- [ ] **M2: Initial code review**: Pshelly's findings, grouped must fix /
  should fix / consider, agreed with the human (plan section B).
- [ ] **M3: Comments and documentation pass with Commela** (plan section C).
- [ ] **M4: Automated test suite**: CRITICAL, there are no automated tests
  today; only a manual demo script (plan section D).

## Plan variants

| Plan file | Status | Notes |
|---|---|---|
| `plans/ozologger-powershell-module-onboarding-plan-1.md` | Selected | Onboarding plan written by Pshelly, 2026-12-04 |
