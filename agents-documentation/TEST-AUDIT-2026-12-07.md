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
