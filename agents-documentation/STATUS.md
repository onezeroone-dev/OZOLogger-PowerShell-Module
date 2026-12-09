# Status: resume here

Last handoff: 2026-12-08 (after the 1.2.1 republish)

**OZOLogger 1.2.1 is released and on the PowerShell Gallery with every file
signed** (2026-12-08: PR #7,
https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/releases/tag/v1.2.1;
published by the human with OZO-Publish-PowerShell 2.0.0). It replaces
1.2.0, whose Gallery `OZOLogger.psd1` was unsigned (the publish tool's v1
signed the wrong manifest). No module code change; it also ships
`Documentation/Verified-Upgrade.md` (Commela's docs change, below). Checked
independently: `-VerifyOnly` "Verified" (exit 0), and the Verified-Upgrade
check passed every file (`.psd1` and `.psm1` signed by Sectigo
`19427FB7...529D`). The page keeps the 1.2.0 pin so existing installs still
pass. Immutable releases are on (the human, 2026-12-08). 1.2.1's suite:
126 passed, exit 0 in pwsh 7.6 and 5.1 (the consultant's run; Contesta
skipped with the human's approval, as nothing executable changed).

**1.2.0** (GitHub 2026-12-07, Gallery 2026-12-08) carried the 2026-12-07 work:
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
   raising it to 1.2.1 is part of OZO Lab's pin review, not this repo's
   work.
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
   together with OZOTaskScheduler's logging redesign. Also (from
   OZO-Publish-PowerShell, 2026-12-08): `Write`'s console `Write-Error`
   (repo `OZOLogger/OZOLogger.psm1:87`, installed 1.1.0 `:39`) reads as a
   crash of the calling script, prints an error record after the message
   and adds to `$Error`. OZO-Publish-PowerShell works around it by turning
   console output off for errors and writing a red host line itself
   (its DECISIONS.md D6). Consider a red host line, or an opt-in option
   for it, kept backwards compatible.
6. **Stray tag `v.1.0.2`** (note the dot after `v`) is in this repo next to
   the normal `v*` tags (found 2026-12-08 during OZO-Publish-PowerShell's
   tag pinning). Ask the human whether to delete it; check first that
   nothing (Gallery page, OZO-Lab pins, releases) refers to it.

## Done but unverified

- The 4100 rendering and truncation on Windows Server 2025 (checked on
  Windows 11 only).
- The test runner's event-log canary has never fired for real (validated
  against synthetic XML only).

## Open questions

- Optional: rename `Documentation/OZOLogger Class.md` (the space) to
  `OZOLogger.md` like OZOTaskScheduler's class pages? It would break
  existing links.
