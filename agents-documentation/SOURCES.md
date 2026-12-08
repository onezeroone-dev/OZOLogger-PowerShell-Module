# Sources

| Source | Accessed | What it established | Status |
|---|---|---|---|
| [../README.md](../README.md), [../CHANGELOG.md](../CHANGELOG.md) | 2026-12-04 | Purpose, event IDs and logs, release history (CHANGELOG to 1.1.1) | Current |
| [../OZOLogger/OZOLogger.psd1](../OZOLogger/OZOLogger.psd1), [../OZOLogger/OZOLogger.psm1](../OZOLogger/OZOLogger.psm1) | 2026-12-04 | Manifest version 1.1.0, exports, class and function behaviour | Current |
| [../OZOLogger-test.ps1](../OZOLogger-test.ps1) | 2026-12-04 | Manual demo that writes real events | Current |
| `../../OZOTaskScheduler-PowerShell-Module/agents-documentation/KNOWLEDGE.md` | 2026-12-04 | Verified behaviour of OZOLogger's console errors for callers; house style for agent docs and Pester layout | Current |
| Onboarding probe (child pwsh 7 and 5.1, `New-WinEvent` faked) | 2026-12-04 | The `Write-OZOProvider` source-name regression | Current |
| `Get-Command New-WinEvent` (local, pwsh 7) | 2026-12-04 | `-Payload` is positional (position 2), so the 4100 fallback call binds correctly | Current |
| `~/.claude/skills/handoff/SKILL.md` | 2026-12-04 | Layout and rules for these files | Current |
| Linny's read-only check of the 4100 template (`Get-WinEvent -ListProvider`, Windows 11 26300) | 2026-12-07 | Field names and rendering (ContextInfo, UserData, Payload), level Information; see REVIEW "C5" | Current (Server 2025 unchecked) |
| `wevtutil gl` on both logs (Lawra) | 2026-12-07 | Default read/write access for interactive, service and batch logons; Event Log Readers read | Current (workstation defaults) |
| [../../claude/global-projects/ozo-systems-automation/LICENCE-SWEEP-2026-12-07.md](../../claude/global-projects/ozo-systems-automation/LICENCE-SWEEP-2026-12-07.md) | 2026-12-07 | Licence notice texts and years | Current |
| [TEST-AUDIT-2026-12-07.md](TEST-AUDIT-2026-12-07.md) | 2026-12-07 | Contesta's audit and mutation results | Current |
