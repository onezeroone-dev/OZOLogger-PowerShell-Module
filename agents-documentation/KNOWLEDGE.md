# Knowledge

Labels: **Verified** (observed or tested, with evidence) · **Inferred**
(reasoned, not tested) · **Hypothesis** (to be tested)

## Environment and commands

- **Tests (Pester 5.5+, unelevated), from the repo root, run both:**
  - `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1`
  - `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1`

  Exit 0 only when the whole run passed; otherwise the number of failed
  tests, containers and blocks (at least 1). Add `-Output Detailed` for
  per-test lines. **Verified** 2026-12-26 (Contesta, official, 1.2.2): 136 passed,
  0 failed, 0 skipped, exit 0, on PS 7.6.11 and 5.1.26100.10248 with Pester
  6.2.0 (2026-12-25: 130; 2026-12-07: 126).
- **Test safety layers:** every test file mocks `New-WinEvent`
  (`-ModuleName OZOLogger`) fail-closed in its top-level `BeforeAll`, and
  mocks `Get-WinEvent` so the provider check never depends on the
  machine (`Clear-OZOTestProviderCache` resets the once-per-import cache
  before each test); the
  runner refuses an elevated session; after the run it searches
  `One Zero One/Operational` and PowerShell/Operational 4100 for events
  carrying the tests' marker `OZOLoggerUnitTest` (the 4100 search also
  requires `UserData` = `Script output.`, because Windows PowerShell 5.1
  logs its own 4100 events for errors the tests raise) and exits 1 if any
  leaked.
  The "One Zero One" provider **is registered on ZA-XPS-8940**, so a broken
  mock would write real events there. Console branches are tested by
  mocking the private `Test-OZOLoggerUserInteractive`. **Verified**
  2026-12-07.
- **Import in tests:** `Tests/Support/Import-OZOLoggerUnderTest.ps1` imports
  the repo copy once per session (5.1 class pitfall) and throws if another
  OZOLogger (for example the Gallery copy) is already loaded.
- **Manual demo:** `OZOLogger-test.ps1` writes six real events; lab only.
- **Static checks:** `Invoke-ScriptAnalyzer -Path . -Recurse -Settings
  .\PSScriptAnalyzerSettings.psd1`. **Verified** 2026-12-07 (1.25.0):
  clean, Information level too. The ShouldProcess warning on
  `New-OZOLogger` is suppressed in code with a justification.
- **Packaging:** `Compress-PSResource -Path .\OZOLogger -DestinationPath
  <dir>` builds `OZOLogger.<version>.nupkg` locally without publishing; it
  contains `LICENSE`, the .psd1 and the .psm1 (no `FileList` needed).
  **Verified** 2026-12-07 (PSResourceGet 1.2.1). That `Publish-Module`
  (PowerShellGet 2) packs the whole folder the same way is **Inferred**.
- **Encodings:** the manifest is UTF-8 with BOM and CRLF since 2026-12-07
  (D4; it was UTF-16LE, which Git treated as binary). A module test pins it.
- **Faking the event log for tests:** define a `New-WinEvent` function in
  the module's scope (`& (Get-Module OZOLogger) { function script:New-WinEvent
  { param($ProviderName,$Id,$Payload) ... } }`, or Pester's
  `Mock -ModuleName OZOLogger New-WinEvent`). The class's `Write` method
  then calls the fake. **Verified** (2026-12-04, pwsh 7 and 5.1).

## Architecture and key facts

- **Licence:** GPL-3.0-only from 1.2.2; 1.2.1 and earlier stay GPL-2.0-only (D7). Both `LICENSE` copies are held by a test to the LF-normalised SHA-256 `3972dc9744f6499f0f9b2dbf76696f2ae7ad8af9b23dde66d6af86c9dfb36986`. gnu.org was unreachable on 2026-12-26; Contesta matched that hash to the Internet Archive's capture of gnu.org's `gpl-3.0.txt` and to GNU coreutils' `COPYING`. The "no GPL-2" test skips CHANGELOG, `Tests/` and `agents-documentation/`.
- Manifest `OZOLogger/OZOLogger.psd1`: version **1.2.2** since 2026-12-26 (was 1.2.0 when this was written; D2: 1.1.1 is
  skipped), `PowerShellVersion = '5.1'`, `CompatiblePSEditions` Desktop
  and Core, exports `New-OZOLogger` and `Write-OZOProvider`. The Gallery
  has 1.1.0 (2025-02-16), which is the baseline for backwards compatibility.
  **Verified** 2026-12-07.
- `OZOLogger.Write($Message,$Level)` (`Write-OZOProvider` goes through it,
  so both paths behave the same): success/information map to event 1000,
  warning 1001, error 1002, on provider "One Zero One". Unknown levels
  become Information; `Events` gets `{Level, Message}` with the level
  normalised (Success, Information, Warning, Error), before any console
  output. **Verified** by tests, 2026-12-07.
- **Provider check (C5, D3):** private `Test-OZOLoggerProvider` calls
  `Get-WinEvent -ListProvider 'One Zero One'` once per module import and
  caches the answer in `$script:OZOLoggerProviderAvailable`. If missing,
  the install hint goes to the verbose stream once per import (human's
  choice: no new output for existing scripts), and every event goes straight
  to `Microsoft-Windows-PowerShell` 4100 with payload `scriptName`,
  exactly `Script output.`, message (the 1.1.0 marker, so admins' XPath
  filters on `UserData='Script output.'` keep working). If the provider is
  present but a write fails, the same 4100 fallback is used. If both fail,
  `Write-Verbose` only; the caller isn't stopped. A provider installed
  mid-session isn't seen until the module is imported again. **Verified** by
  tests, 2026-12-07.
- **Verbose visibility:** the hint and failures reach the console with
  `Write-OZOProvider -Verbose` or a global `$VerbosePreference = 'Continue'`; a caller's
  own `-Verbose` on its function does **not** reach a class `.Write()`
  call. **Verified** 2026-12-07 (pwsh 7 and 5.1).
- **Size:** the event message is truncated to 30,000 characters ending in
  ` [truncated]` (ETW's 64 KB limit; oversized events were lost). The
  console and `Events` keep the full message. The exact headroom under
  64 KB is unverified. **Verified** by tests for the truncation itself.
  Since 2026-12-25 (PaulBlart's I1, unreleased) the cut never splits a
  surrogate pair: if the last kept character is the first half of one, the
  result is 29,999 characters. Tests at `Tests/Unit/OZOLogger.Class.Tests.ps1`
  `:206`, `:217`, `:225`, `:232` (30,001-character boundary).
- **Event forging** (PaulBlart, 2026-12-25, Verified): any interactive,
  batch or service logon (and AppContainer processes) can write events to
  both logs with `New-WinEvent`, no module needed. Both channels are
  `isolation: Application`, whose write ACL Windows ignores. Only
  `Security/@UserID` and `Execution/@ProcessID` come from Windows. No OZO
  code reads OZOLogger events back. Details and options:
  [SECURITY-REVIEW-2026-12-25.md](SECURITY-REVIEW-2026-12-25.md) L1.
- **Message content quirks** (PaulBlart, 2026-12-25): `%1`, `%2`, `%%n` in a
  message are expanded when Windows displays the event (stored data
  unchanged); a NUL cuts the rest of the event message; CR/LF and terminal
  escape sequences pass through. All Low, proposals for the human (L2-L4).
- **4100 template** (Linny, 2026-12-07): ContextInfo (%1, script name),
  UserData (%2, `Script output.`), Payload (%3, message); always level
  Information. **Verified on Windows 11 only; confirm on Windows Server 2025
  in the AD lab.**
- Console output happens only when `writeOutput` is True and the private
  `Test-OZOLoggerUserInteractive` (`[Environment]::UserInteractive`) is
  True: success uses `Write-Host -ForegroundColor "Green"`, information
  `Write-Host`, warning `Write-Warning`, error `Write-Error`.
  **Verified** by tests.
- How the console errors behave for callers (not catchable with
  `-ErrorAction`, made terminating by a global `$ErrorActionPreference =
  'Stop'`) is recorded in OZOTaskScheduler's KNOWLEDGE.md, section "How
  OZOLogger errors behave". **Verified** there by Commela, 2026-12-03.
- A class method's `Write-Error` ignores the caller's local
  `$ErrorActionPreference`; only the global one stops it.
  `Write-OZOProvider -ErrorAction` works. **Verified** 2026-12-07; tests pin
  it.

## Pitfalls and fixes

- **`Write-OZOProvider` logs the wrong source name.** It calls
  `New-OZOLogger`, which takes the script name from
  `$MyInvocation.ScriptName`; called from inside the module, that is
  `OZOLogger.psm1`. With `New-WinEvent` faked and the call made from a
  script named `caller-script.ps1`, `Write-OZOProvider` recorded
  `OZOLogger.psm1:` while `New-OZOLogger` recorded `caller-script.ps1:`.
  **Verified** (2026-12-04, pwsh 7 and 5.1). Introduced by the 1.1.1 change
  "revised Write-OZOProvider to use New-OZOLogger" (per CHANGELOG). **Fixed**
  2026-12-07 (F1): `Write-OZOProvider` takes `$MyInvocation.ScriptName`
  itself, as 1.1.0 did; tests cover script and command-line callers.
- **README names the log tree wrongly:** it says "Services and Applications
  Logs"; Event Viewer calls it "Applications and Services Logs". A docs fix
  for Commela. **Verified** (Commela, 2026-12-05, while documenting
  OZO-PowerShell-Script-Template).

## Hypotheses to test

- The 4100 template and the 30,000-character truncation on Windows Server
  2025 (AD lab). **Hypothesis** until checked there.
- `Publish-Module` (PowerShellGet 2) includes `OZOLogger/LICENSE` like
  `Compress-PSResource` does. **Inferred**.
