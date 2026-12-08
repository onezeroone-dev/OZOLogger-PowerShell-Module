# Status: resume here

Last handoff: 2026-12-07

**OZOLogger 1.2.0 is released and published.** GitHub release `v1.2.0`
(2026-12-07) and the PowerShell Gallery (`Find-Module OZOLogger` reports
1.2.0, published 2026-12-08, signed by the human). The 2026-12-07 work:
Pester suite, review and fixes
([REVIEW-2026-12-07.md](REVIEW-2026-12-07.md), DECISIONS D2 to D5),
rewritten docs, licence notices, UTF-8 manifest, `.gitattributes`.

**Tests:** Contesta's official run on 2026-12-07: **Green and sound**,
126 passed, 0 failed, 0 skipped, exit 0, on PS 7.6.10 and Windows
PowerShell 5.1.26100.9818 (Pester 6.2.0), mutation-checked
([TEST-AUDIT-2026-12-07.md](TEST-AUDIT-2026-12-07.md)). Commands in
[KNOWLEDGE.md](KNOWLEDGE.md#environment-and-commands).

## Blocker

None.

## Next steps

1. **OZO-Lab** pins OZOLogger 1.1.0 (OZO-Lab's KNOWLEDGE.md, "Pins");
   raising it to 1.2.0 is OZO-Lab's own next step, not this repo's.
2. **When the AD lab is back (Linny):** confirm the 4100 template and the
   30,000-character truncation on Windows Server 2025 (KNOWLEDGE,
   Hypotheses).
3. **Dependents to check against 1.2.0:** OZOFiles calls
   `Write-OZOProvider` without declaring OZOLogger; OZO-AD-Windows-Enable-
   BitLocker defines its own `Write-OZOProvider` (noted in its KNOWLEDGE).
4. **Later, PaulBlart:** any signed-in user can write events to both logs,
   so OZOLogger events can be forged (REVIEW, "For a future security
   review"). The standards tracker's Security column waits on this.
5. **Later, a 2.0.0 question:** `.Write()` console errors follow only the
   global `$ErrorActionPreference` (S1); change only in a major version,
   together with OZOTaskScheduler's logging redesign.

## Done but unverified

- The 4100 rendering and truncation on Windows Server 2025 (checked on
  Windows 11 only).
- The test runner's event-log canary has never fired for real (validated
  against synthetic XML only).

## Open questions

- Optional: rename `Documentation/OZOLogger Class.md` (the space) to
  `OZOLogger.md` like OZOTaskScheduler's class pages? It would break
  existing links.
