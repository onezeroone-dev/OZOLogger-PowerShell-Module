# OZOLogger PowerShell Module: onboarding plan (variant 1)

Status: **Done** 2026-12-07. M1 to M5 finished; later work is in STATUS.md.

Written by Pshelly, 2026-12-04.

OZOLogger is published to the PowerShell Gallery and is a dependency of
OZOTaskScheduler, OZORegistry, OZO-Publish-PowerShell and (undeclared)
OZOFiles. **Backwards compatibility is a hard constraint**, and the bar is
higher than usual: a change in console or error behaviour here changes the
behaviour of every dependent module.

## A. Read and understand the project (M1)

Done in onboarding on 2026-12-04, recorded in
[../KNOWLEDGE.md](../KNOWLEDGE.md). To refresh it:

1. Read `README.md`, `CHANGELOG.md`, the manifest and `OZOLogger.psm1`.
2. Read the "How OZOLogger errors behave" section of OZOTaskScheduler's
   KNOWLEDGE.md.
3. Don't run `OZOLogger-test.ps1` on the workstation (it writes real
   events); use the lab client if a real run is needed.

## B. Initial code review (M2, Pshelly)

**Scope:** `OZOLogger/OZOLogger.psm1`, the manifest and
`OZOLogger-test.ps1`.

**Checks:** PSScriptAnalyzer (add a settings file); 5.1 and 7 (the module is
Windows-only by nature, since it uses the Windows Event Log: say so in the
manifest with `CompatiblePSEditions` and docs); error handling in `Write`;
use of `Write-Host` versus the information stream; strict mode.

**Public API to protect:** `New-OZOLogger`, `Write-OZOProvider` (`-Level`,
`-Message`, `-WriteToConsole`), the `OZOLogger` class (`Write`,
`SetConsoleOutput`, `writeOutput`, `Events`), event IDs and payload layout.

**Candidates already seen** (to confirm in the review):

- *Must fix:* `Write-OZOProvider` logs `OZOLogger.psm1:` as the source
  instead of the caller's script (verified; see KNOWLEDGE.md). Fix by
  resolving the caller in `Write-OZOProvider` (for example from
  `$MyInvocation.ScriptName` there, or `Get-PSCallStack`) and passing it in,
  without changing `New-OZOLogger`'s behaviour for direct callers.
- *Must fix (release hygiene):* manifest version 1.1.0 versus CHANGELOG
  1.1.1. Establish what the Gallery has before the next release.
- *Should fix:* `Write-Error` inside a class method is invisible to callers'
  `-ErrorAction` and becomes terminating under a global
  `$ErrorActionPreference = 'Stop'` (verified in OZOTaskScheduler). Any
  change must be opt-in or a major version; coordinate with
  OZOTaskScheduler's planned 2.0.0 logging redesign.
- *Should fix:* `Write-OZOProvider` has no `.LINK`; `New-OZOLogger` has
  no `[CmdletBinding()]`; `[PSCustomObject]` type constraint on a class
  instance in `Write-OZOProvider`.
- *Consider:* remove the commented-out old `Write-OZOProvider`; fix the
  `"Gree"` typo (works today via enum prefix matching); `-Level` could get a
  `[ValidateSet()]`, but that would turn today's silent fallback to
  Information into an error, so it is **not** compatible unless the set
  includes a catch-all; keep the fallback.

**Output:** findings grouped **must fix / should fix / consider**, each with
`path:line`, why and the fix, to the human before changes.

## C. Comments and documentation pass (M3, with Commela)

- Comments in the OZOTaskScheduler house style; real `.SYNOPSIS` text;
  `.LINK` and `.OUTPUTS` everywhere.
- The README's "Reviewing Events" section names the fallback log
  "Services and Applications Logs"; Event Viewer calls it "Applications and
  Services Logs". Check it.
- Document the console-error behaviour from OZOTaskScheduler's findings in
  this module's own docs, since that's where callers will look.
- Add the README credits section from the Contributors list.

## D. Automated test suite (M4): CRITICAL

There are **no automated tests**, only a demo that writes real events.
Under the global testing standard that is a critical gap, and doubly so for
a module that other published modules depend on.

Proposed Pester 5 suite:

- `Tests/Invoke-UnitTests.ps1` (Pester 5.5+ imported explicitly; runs under
  `pwsh -NoProfile -File` and `powershell.exe -NoProfile -ExecutionPolicy
  Bypass -File`; exits with the failure count).
- `Mock -ModuleName OZOLogger New-WinEvent` in every test: assert provider,
  ID and payload per level; make the "One Zero One" call throw to test the
  4100 fallback; never touch the real log.
- Console behaviour: assert `Write-Warning`/`Write-Error` output and
  `Write-Host` (information stream 6) with `writeOutput` on and off. Note
  `[Environment]::UserInteractive` can't be mocked; test both branches by
  wrapping it in a small internal function, or accept one branch per run.
- Source name: tests that call `New-OZOLogger` and `Write-OZOProvider` from
  a script file in `TestDrive:` and assert the recorded name (the
  regression above).
- `Events` list contents and unknown-level fallback.
- Module test: manifest exports and version match the code and CHANGELOG.
- Pitfall from OZOTaskScheduler: in 5.1, import a module with classes only
  once per test session.

## Teammates

- **Commela:** section C.
- **Lawra:** event messages can carry personal data (user names, paths) into
  the event log; a short privacy note in the docs may be worth her view.
  Also the usual licence check before the next Gallery release.
- **Contesta:** once the suite is meant to be complete.
- **Linny:** whether the 4100 fallback and the "One Zero One" provider are
  the right event-log design for servers is a server-administration
  question worth his opinion.
