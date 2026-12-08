# Status: resume here

Last handoff: 2026-12-07

**OZOLogger 1.2.0 is released on GitHub (v1.2.0, 2026-12-07) and waits for the human to sign and publish it.** On 2026-12-07 Pshelly
built a Pester suite, reviewed the code and fixed everything the human
approved ([REVIEW-2026-12-07.md](REVIEW-2026-12-07.md), DECISIONS D3 to
D5); Linny advised on the 4100 fallback; Commela rewrote the help, README
and documentation pages; Lawra checked the notices ("clear with nits", nits
fixed). The manifest is now UTF-8 with BOM (D4), the module folder carries
LICENSE, and the repo has a `.gitattributes` (CRLF). Version 1.1.1 is
skipped (D2).

**Tests:** Contesta's official run on 2026-12-07: **Green and sound**,
126 passed, 0 failed, 0 skipped, exit 0, on PS 7.6.10 and Windows
PowerShell 5.1.26100.9818 (Pester 6.2.0), mutation-checked; no real events
written. Audit: [TEST-AUDIT-2026-12-07.md](TEST-AUDIT-2026-12-07.md).
Commands in [KNOWLEDGE.md](KNOWLEDGE.md#environment-and-commands).

## Blocker

None. Private vulnerability reporting is on (confirmed 2026-12-07).

## Next steps

1. **The human** signs the module with OZO-Publish-PowerShell and publishes
   1.2.0 to the PowerShell Gallery. GitHub release `v1.2.0` was created on
   2026-12-07:
   https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/releases/tag/v1.2.0
   Before publishing, check the package includes `OZOLogger/LICENSE`
   (`Compress-PSResource` verified it; `Publish-Module` inferred). Then
   confirm with `Find-Module OZOLogger -RequiredVersion 1.2.0` and mark M5
   done in PLAN.md.
2. **After publishing:** OZO-Lab pins OZOLogger 1.1.0 (its KNOWLEDGE.md,
   "Pins"); raising the pin is OZO-Lab's own next step.
3. **Later, in the AD lab (Linny):** confirm the 4100 template and the
   30,000-character truncation on Windows Server 2025 (KNOWLEDGE,
   Hypotheses).
4. **Later:** dependents to check against 1.2.0: OZOFiles calls
   `Write-OZOProvider` without declaring OZOLogger; OZO-AD-Windows-Enable-
   BitLocker defines its own `Write-OZOProvider` (noted in its KNOWLEDGE).
5. **Later, PaulBlart:** both logs let any signed-in user write events, so
   OZOLogger events can be forged (REVIEW, "For a future security review").
6. **Later, a 2.0.0 question:** `.Write()` console errors follow only the
   global `$ErrorActionPreference` (S1); change only in a major version,
   together with OZOTaskScheduler's logging redesign.

## Done but unverified

- The 4100 rendering and truncation on Windows Server 2025 (checked on
  Windows 11 only).
- That `Publish-Module` (PowerShellGet 2) packs `OZOLogger/LICENSE`.
- The test runner's event-log canary has never fired for real (validated
  against synthetic XML only).

## Open questions

- None blocking. Optional: rename `Documentation/OZOLogger Class.md` (the
  space) to `OZOLogger.md` like OZOTaskScheduler's class pages? It would
  break existing links.
