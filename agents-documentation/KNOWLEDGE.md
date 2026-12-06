# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Tests:** no automated tests exist. `OZOLogger-test.ps1` in the repo root
  is a manual demo: it imports the repo copy and writes three real events
  through each API (and to the console). Don't run it as a test on the
  workstation; it adds events to the event log. **Verified** (read
  2026-12-04).
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Severity
  Warning,Error` (no settings file). **Verified** (2026-12-04,
  PSScriptAnalyzer 1.25.0): one warning,
  PSUseShouldProcessForStateChangingFunctions on `New-OZOLogger` (a "New"
  verb that only builds an object; arguably a false positive).
- **Faking the event log for tests:** define a `New-WinEvent` function in
  the module's scope (`& (Get-Module OZOLogger) { function script:New-WinEvent
  { param($ProviderName,$Id,$Payload) ... } }`, or Pester's
  `Mock -ModuleName OZOLogger New-WinEvent`). The class's `Write` method
  then calls the fake. **Verified** (2026-12-04, pwsh 7 and 5.1).

## Architecture and key facts

- Manifest `OZOLogger/OZOLogger.psd1`: version **1.1.0**,
  `PowerShellVersion = '5.1'`, exports `New-OZOLogger` and
  `Write-OZOProvider`. CHANGELOG.md's newest entry is **1.1.1**
  (2026-Aug-16). The workstation has 1.1.0 installed from the Gallery.
  **Verified**; which version the Gallery holds now is unknown.
- `OZOLogger.Write($Message,$Level)`: levels success/information map to
  event 1000, warning 1001, error 1002, on provider "One Zero One"; any
  failure falls back to `Microsoft-Windows-PowerShell` event 4100 with the
  payload (script name, an install hint, message). Unknown levels become
  information. Every call appends `{Level, Message}` to the public `Events`
  list. **Verified** by reading.
- Console output happens only when `writeOutput` is True and
  `[Environment]::UserInteractive` is True: success uses `Write-Host
  -ForegroundColor "Gree"`, information `Write-Host`, warning
  `Write-Warning`, error `Write-Error`. **Verified** by reading.
- `"Gree"` works: PowerShell's enum conversion accepts the unambiguous
  prefix, so `[ConsoleColor]'Gree'` is `Green` in both 5.1 and 7. It's a
  typo, not a bug. **Verified** (2026-12-04).
- How the console errors behave for callers (not catchable with
  `-ErrorAction`, made terminating by a global `$ErrorActionPreference =
  'Stop'`) is recorded in OZOTaskScheduler's KNOWLEDGE.md, section "How
  OZOLogger errors behave". **Verified** there by Commela, 2026-12-03.
- A commented-out older `Write-OZOProvider` sits at the bottom of
  `OZOLogger.psm1`. **Verified**.

## Pitfalls and fixes

- **`Write-OZOProvider` logs the wrong source name.** It calls
  `New-OZOLogger`, which takes the script name from
  `$MyInvocation.ScriptName`; called from inside the module, that is
  `OZOLogger.psm1`. With `New-WinEvent` faked and the call made from a
  script named `caller-script.ps1`, `Write-OZOProvider` recorded
  `OZOLogger.psm1:` while `New-OZOLogger` recorded `caller-script.ps1:`.
  **Verified** (2026-12-04, pwsh 7 and 5.1). Introduced by the 1.1.1 change
  "revised Write-OZOProvider to use New-OZOLogger" (per CHANGELOG). Not
  fixed yet.
- **README names the log tree wrongly:** it says "Services and Applications
  Logs"; Event Viewer calls it "Applications and Services Logs". A docs fix
  for Commela. **Verified** (Commela, 2026-12-05, while documenting
  OZO-PowerShell-Script-Template).

## Hypotheses to test

- Every message written through the 4100 fallback repeats the long "Please
  install the One Zero One provider" hint. **Hypothesis**: confirm in the
  lab (or with a fake) whether that's wanted on every event.
