# Test audit, 2026-12-07 (Contesta)

**Verdict: Green and sound.** 122/122 on PS 7.6.10 and 5.1.26100.9818
(Pester 6.2.0), exit 0, at 5427eee. No real events written (independent
log searches). Fail-closed mocks sound; every behaviour test asserts a
positive `Should -Invoke` count. The canary is validated only against
synthetic XML (firing it would need real events).

Mutation testing: 27 of 29 mutants killed, including every F1-F5 and C5
behaviour. Survived:

- **M17** `OZOLogger.psm1:142`: no test writes an empty or `$null`
  message; removing `[AllowEmptyString()]` goes unnoticed. Add a test.
- **M16** `OZOLogger.psm1:57`: nothing checks the verbose message when the
  provider write fails but 4100 succeeds. Add a test.

Other findings:

- Missing (minor): help example 4 (`Write-OZOProvider -Verbose` shows a
  write failure) has no test.
- Fragile `Tests/Unit/OZOLogger.Class.Tests.ps1:124`: leaves console output
  on, printing a stray `Write-Error` each run; call `SetConsoleOutput("off")`.
- Note `Tests/Unit/Module.Tests.ps1:1-8` has no fail-closed `New-WinEvent`
  mock although KNOWLEDGE says every file has one; add it.
- Note `Tests/Invoke-UnitTests.ps1:71-76`: an unreadable log only writes a
  verbose message; consider a warning.
- Note: the 4100 canary only catches leaks still carrying "Script output.";
  accepted (needs two faults at once).
- Note `OZOLogger.Class.Tests.ps1:48-52` can't fail (`[Void]` method);
  harmless.
- For Commela: `KNOWLEDGE.md` lines 67, 98-99 and 113 were mangled by a
  scripted edit that expanded `$` variables; `README.md:144` Pester install
  needs `-Force`.
- STATUS.md is stale (2026-12-04).

Not checked: the 4100 template and truncation on Windows Server 2025.

## Rerun 2026-12-25 (Contesta)

**Verdict: Green and sound.** 129/129, exit 0, on PS 7.6.11 and
5.1.26100.10248 (Pester 6.2.0), uncommitted tree on `development` at
`8ffbe41` (I1 fix, three new tests, README note). Runs from the repo root,
unelevated: `pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1` and, from
Git Bash, `env -u PSModulePath powershell.exe -NoProfile -ExecutionPolicy
Bypass -File '.\Tests\Invoke-UnitTests.ps1'`. One run each, no failures,
no skips, no leak warning from the runner.

New tests (`Tests/Unit/OZOLogger.Class.Tests.ps1:206`, `:217`, `:225`)
cover the boundaries that matter: high surrogate at the last kept index
29,987 (`:206`), a pair ending exactly at the cut (`:217`, low surrogate at
29,987) and a plain character at the cut (`:225`). Each asserts an exact
expected string written out in full and its length, so none is hollow.
Old code (`git show HEAD`): only `:206` fails, on 7 and 5.1, as Pshelly
reported.

Mutants (scratch copies of `OZOLogger` and `Tests` only; the copies lack
`LICENSE` and `CHANGELOG.md`, so two Module tests fail in every copy; a
control copy of the fixed code failed only those two, on both hosts).
Results identical on 7 and 5.1:

| ID | Change at `OZOLogger.psm1:150-157` | Killed by | Result |
|---|---|---|---|
| OLD | 1.2.1 code (no surrogate check) | `:206` | killed |
| MI1 | drop `$KeepLength--` | `:206` | killed |
| MI2 | check index `$KeepLength` (one too far) | `:206` | killed |
| MI3 | check index `$KeepLength - 2` | `:206`, `:217` | killed |
| MI4 | `IsLowSurrogate` instead of `IsHighSurrogate` | `:206`, `:217` | killed |
| MI5 | `IsSurrogate` (either half) | `:217` | killed |
| MI6 | always decrement | `:217`, `:225`, three older truncation tests | killed |
| MI7 | decrement by 2 | `:206` | killed |
| MB1 | `-gt ($Limit + 1)` (pre-existing line `:148`) | none | **survived** |

Findings:

- Missing (minor, pre-existing; Pshelly): MB1 survives because no test
  writes a message of exactly 30,001 characters, so the limit could move by
  one unnoticed. Test: write `$OZOTestMarker` padded to 30,001 characters;
  assert `$Payload[1]` is the first 29,988 characters plus ` [truncated]`,
  length 30,000.
- Note: a lone high surrogate at index 29,987 followed by a non-surrogate
  (malformed input) is now dropped too; harmless, no test needed.
- Note: `-ceq` is culture-aware (powershell-pitfalls), but each new test
  also pins the length, so it can't pass on a wrong string.
- Note: surrogate handling is tested on the provider path only; the 4100
  path and `Write-OZOProvider` call the same private function, and their
  existing truncation tests killed MI6. Enough.
- All 2026-12-07 findings are closed: M17 and M16 now have tests
  (`:48`, `:87`), help example 4 has one (`Write-OZOProvider.Tests.ps1:65`),
  `Module.Tests.ps1` mocks `New-WinEvent` fail-closed.
- Security review gaps: none that tests should pin now. L2, L3 and L4 are
  proposals that would change event text, so tests for them wait for the
  human's decision; L1 is documentation.

Changed files (`OZOLogger.psm1`, `OZOLogger.Class.Tests.ps1`, `README.md`,
this file): ASCII, no control characters, CRLF throughout, no BOM.

Not checked: the README note's wording and links (Commela's); the
SYSTEM-only XPath in Event Viewer; truncation on Windows Server 2025.

### Addendum 2026-12-25, later (Contesta)

**Still Green and sound.** 130/130, exit 0, on PS 7.6.11 and
5.1.26100.10248 (same commands as above). Since the rerun Pshelly added
the MB1 test (`Tests/Unit/OZOLogger.Class.Tests.ps1:232`, exactly 30,001
characters) and reworded comments at `OZOLogger/OZOLogger.psm1:151`,
`:153` and test `:207`. `git diff HEAD` of the psm1 shows the same code
lines as before; only comments changed.

- MB1 (`-gt ($Limit + 1)` at `OZOLogger.psm1:148`), re-run in a scratch
  copy that includes `LICENSE` and `CHANGELOG.md`: **killed** on 7 and
  5.1, by `:232` alone (129 passed, 1 failed, exit 1 on both).
- The missing-test finding above is closed. No open findings.
