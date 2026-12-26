# Decisions

Append-only. Newest at the bottom. To change a decision, add a new entry that
supersedes the old one, and note that in the old entry.

## D1: Work on branch `development` for onboarding (2026-12-04)

- **Decision:** onboarding work (agent documentation, then review, docs and
  tests) happens on the `development` branch.
- **Alternatives:** a dedicated agent branch per milestone.
- **Why:** decided by the human, 2026-12-04; the consultant checked the
  branch out before onboarding started.
- **Revisit if:** a milestone grows large enough to want its own branch.

## D2: Why v1.1.1 never reached the Gallery; next version skips it (2026-12-07)

- **Finding:** the GitHub release `v1.1.1` (2026-08-17) carries a manifest
  that still says `ModuleVersion = '1.1.0'`, so it could not be published
  over the Gallery's 1.1.0. The Gallery's latest is 1.1.0 (2025-02-16).
- **Decision (proposed by the consultant):** the next release is 1.1.2 or
  higher (1.2.0 if it adds features), never 1.1.1, so a Gallery 1.1.1 can't
  differ from the GitHub tag of the same name.
- **Also:** the human made OZO and OZOLogger the priority of the 2026-12-07
  pass, since most other OZO modules and scripts depend on them.

## D3: 1.2.0 fix list and error containment (2026-12-07)

- **Decision:** the human approved Pshelly's fix list from
  [REVIEW-2026-12-07.md](REVIEW-2026-12-07.md): F1, F2, F4, F5, S2 to S7,
  C1, C2, C3 and C7. Next version **1.2.0**. **F3:** contain the failure
  when both event-log writes fail (Write-Verbose, not Write-Warning); the
  console output and `Events` entry still happen.
- **Why:** a logger that crashes its caller over logging is worse than one
  that quietly fails to log; 1.1.0 already crashed there. Everything else
  restores 1.1.0 behaviour or touches only unpublished members.
- **Alternatives:** contain plus Write-Warning (noisy where the provider is
  never registered); keep throwing.
- **Also decided:** C5 (the 4100 payload) waits for Linny's advice.

## D4: Manifests become UTF-8 with BOM (2026-12-07, whole module family)

- **Decision:** convert the UTF-16LE manifest to UTF-8 with BOM; applies to
  all seven OZO modules.
- **Why:** Git treats UTF-16LE as binary, so manifest diffs were invisible;
  that's how the v1.1.1 version slip went unseen. The content is pure
  ASCII, read identically by 5.1 and 7.

## D5: The 4100 fallback after Linny's advice (2026-12-07)

- **Decision (the human):** keep the Microsoft-Windows-PowerShell 4100
  fallback for 1.x with exactly `"Script output."` as the middle field in
  both paths (the 1.1.0 marker admins filter on). Check for the provider
  once per import; if it's missing, give the install hint once per import
  with **Write-Verbose only**. Truncate messages at about 30,000 characters
  with "[truncated]". One failure policy for the class and
  `Write-OZOProvider`: both contain a failure of both writes.
- **Alternatives:** the hint once via Write-Warning (Linny's suggestion;
  declined because existing scripts would gain output), no hint at all;
  no truncation; `Write-OZOProvider` keeps throwing.
- **Why:** restores the published 1.1.0 behaviour admins depend on, adds no
  new output to existing scripts, and stops losing oversized events.
  Details in [REVIEW-2026-12-07.md](REVIEW-2026-12-07.md), "C5".

## D6: Security review fixes without behaviour change; the rest to the human (2026-12-25)

- **Decision (consultant, overnight, under the human's standing rules for the
  sweep):** from PaulBlart's review
  ([SECURITY-REVIEW-2026-12-25.md](SECURITY-REVIEW-2026-12-25.md); no
  critical, high or medium), fix only what changes nothing for operators:
  I1 (truncation no longer splits a surrogate pair) and the README note on
  forged events (L1 fix 1, wording checked by Lawra). L1 fix 2 (lock the
  channel down), L2 (`%` expansion), L3 (NUL) and L4 (control characters)
  would change event text or who can write, so they wait for the human.
- **Alternatives:** fix L3 now (PaulBlart recommends it; it only stops data
  loss, but it changes the event text); neutralise all control characters
  behind an opt-in switch.
- **Why:** backwards compatibility comes first, and a change to event text is
  an operator-visible change the human decides.
- **Revisit:** when the human decides L1-L4 (STATUS, "Open for the human"),
  or at the 2.0.0 logging redesign.

## D7: 1.2.2 is GPL-3.0-only and is released before the OZO Lab scripts that pin it (2026-12-26, the human)

- **Decision:** release a GPL-3.0-only OZOLogger first; the three OZO Lab
  host scripts (Implement-Prerequisites, Customize-ISOs, Create-VMs) then
  require it by exact version. The version is 1.2.2, a patch: the I1
  truncation fix, the README note and the licence. No behaviour change
  beyond I1.
- **Why:** the scripts are GPL-3.0-only and pin OZOLogger exactly, so a
  GPL-2.0-only pin would hold the licence mix in place until three more
  script releases.
- **Not in it:** L2 to L4 and S1 still wait for 2.0.0 or an opt-in switch;
  L1 is still the human's to decide.
- **Plan:** `~/Git/Orchestrator/claude/plans/ozo-lab-exact-module-versions-plan-1.md`,
  decision 8 and step 4a.
