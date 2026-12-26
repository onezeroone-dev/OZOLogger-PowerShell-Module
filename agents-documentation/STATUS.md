# Status: resume here

Last handoff: 2026-12-26 (1.2.2 built on `development`: GPL-3.0-only, D7; not released)

## Resume here

**1.2.2 is built, committed and pushed on `development` (2026-12-26), not
released.** It holds I1, the README note and the GPL-3.0-only switch (D7);
no other behaviour change. **Contesta: green and sound** (136 passed, 0
failed, 0 skipped, exit 0 on 7.6.11 and 5.1, also `-NonInteractive`; PSSA
0; 38 of 47 mutants killed). Report:
`~/Git/Orchestrator/claude/reviews/2026-12-26-contesta-ozologger-1.2.2.md`.

- **Release 1.2.2 on the human's go:** `merge-release`, the human signs and
  publishes, the consultant verifies the package. The release notes say
  the licence changed and that past releases keep GPL-2.0-only. The
  CHANGELOG row is dated 2026-Dec-26: change it if the release is on
  another day. Three OZO Lab script releases wait for this one.
- **Suggested first, not blocking:** Lawra on the switch's wording, as for
  OZO 1.11.0 and OZOFiles 1.4.0 (the report's "For Lawra": is "versions
  1.2.1 and earlier remain GPL-2.0-only" right for 1.0.0 to 1.1.1, which
  named "GPL version 2"? `Tests/Unit/Module.Tests.ps1:120` holds that
  phrase).
- **Pshelly, low, before or after release** (the report, findings 1 to 4):
  a hollow README test (`Module.Tests.ps1:112-115`); the GPL-2 sweep
  doesn't recurse `OZOLogger/`, filters root files by extension and
  misses "GPLv2" (`:124-131`); a BOM added to LICENSE passes (`:52-62`).
- `Documentation/Verified-Upgrade.md:178` names 1.2.2, so its example
  fails between the merge and the Gallery publish.

## Open for the human

1. **L1, event forging (Low, Verified):** any signed-in user can write events
   to both logs with `New-WinEvent`; the module can't stop it (Application
   isolation ignores the write ACL). Accept it as how these logs work (the
   README note now says so; PaulBlart's recommendation), or ask for a
   Custom-isolation channel in OZO-Windows-Event-Log-Provider-Setup, which
   stops standard-user scripts from writing there. Details:
   [SECURITY-REVIEW-2026-12-25.md](SECURITY-REVIEW-2026-12-25.md).
2. **L2-L4 (Low), proposals that change event text:** neutralise `%`
   sequences, NUL (L3; PaulBlart recommends at least this: it stops silent
   data loss) and other control characters, in 2.0.0 or behind an opt-in
   switch. Not done: each changes what operators see.
3. **Stray tag `v.1.0.2`:** it is the tag of the GitHub release
   "Version 1.0.2" (commit `e5a9ebc`); no `v1.0.2` tag exists, and nothing
   else in Orchestrator refers to it. Deleting it would break that release.
   Recommendation: keep it; optionally add a `v1.0.2` tag at the same commit.
   Not touched.
4. **Next release** (version is the human's call): carries I1 and the README
   note. Commela's proposed CHANGELOG comment is in "Next steps" 1.
5. **Log size:** this workstation's One Zero One log is 1 MB; current
   Provider-Setup sets 20 MB (that repo's work, re-run elevated).
6. PaulBlart's four harmless test events (marked "PaulBlart security
   review repro 2026-12-25") stay in this workstation's logs; clearing needs
   elevation.

## Where things stand

OZOLogger **1.2.1** is released and on the Gallery (2026-12-08). On
`development` since then (unreleased; 1.2.2, above, adds the licence switch): PaulBlart's first security review
(no critical, high or medium; four Low, eight Info), Pshelly's fix for **I1**
(event-message truncation no longer splits a surrogate pair, e.g. an emoji:
`OZOLogger/OZOLogger.psm1:147-157`), tests that fail on 1.2.1, a 30,001-
character boundary test, and a README note "Telling genuine events from
forged ones" (Commela; Lawra: clear with nits, applied). Decisions: D6.

**Tests:** Contesta 2026-12-25, **Green and sound**: 130 passed, 0 failed,
0 skipped, exit 0, on PS 7.6.11 and 5.1.26100.10248 (Pester 6.2.0); mutants
in LOG.md and [TEST-AUDIT-2026-12-07.md](TEST-AUDIT-2026-12-07.md). Commands:
[KNOWLEDGE.md](KNOWLEDGE.md#environment-and-commands).

## Blocker

None. A release waits for the human.

## Next steps

1. **Release (the human decides when):** `merge-release`, then sign and
   publish with OZO-Publish-PowerShell. CHANGELOG row comment proposed by
   Commela: "Fixed: when a message over 30,000 characters was cut short and
   the cut fell inside an emoji or another character stored as two UTF-16
   code units, the event ended in half a character before ` [truncated]`.
   The cut now falls before that character, so such an event is 29,999
   characters long instead of 30,000. Added a README note on telling genuine
   events from forged ones (any signed-in user can write events to both
   logs), with a filter for events written by SYSTEM, and on how Windows
   displays `%` sequences in a message." Licence moves to GPL-3.0-only at
   this release (house rule): LICENSE, README, manifest `LicenseUri`.
2. **Linny, AD lab:** the self-referring `%2` message (L2); the 4100 template
   and truncation on Windows Server 2025; if the human wants L1 fix 2,
   whether a write denied by a Custom-isolation channel throws or is dropped.
3. **OZO-Lab** pins OZOLogger 1.1.0; raising it is OZO Lab's pin review.
4. **Dependents:** OZOFiles calls `Write-OZOProvider` without declaring
   OZOLogger; OZO-AD-Windows-Enable-BitLocker defines its own.
5. **2.0.0 question:** `.Write()` console errors follow only the global
   `$ErrorActionPreference` (S1), and its `Write-Error` reads as a crash of
   the caller (OZO-Publish-PowerShell D6 works around it). Change only in a
   major version or behind an opt-in switch; fold in L2-L4 if the human wants.

## Done but unverified

- L2-L4 repros ran on 7.6.11 only; 5.1 is Inferred. That an event's writer
  can't choose its UserID or ProcessID is Inferred.
- The README's SYSTEM-only filter parses and filters by SID (Commela), but
  this workstation has no SYSTEM-written events to show it returning one.
- The 4100 rendering and truncation on Windows Server 2025.
- The test runner's event-log canary has never fired for real.

## Open questions

- Optional: rename `Documentation/OZOLogger Class.md` (the space)? It would
  break existing links.
- Should OZO change logs get an "Unreleased" convention? (Commela; it would
  apply to every repo.)
