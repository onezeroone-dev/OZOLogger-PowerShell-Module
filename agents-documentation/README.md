# Agent documentation: OZOLogger PowerShell Module

OZOLogger (`OZOLogger` on the PowerShell Gallery) gives OZO scripts and
modules a simple way to write to the Windows Event Log: to the "One Zero
One" provider (events 1000, 1001 and 1002) when it's installed, otherwise to
`Microsoft-Windows-PowerShell` event 4100, and optionally to the console.
It is a dependency of OZOTaskScheduler, OZORegistry, OZO-Publish-PowerShell
and (undeclared) OZOFiles, so its behaviour matters well beyond this repo.

These files carry project state between sessions. They're written for an
agent, but they're readable by the human. They're maintained by the
`handoff` skill.

## Reading order for a new session

1. [STATUS.md](STATUS.md): where things stand and what to do next. Start here.
2. [PLAN.md](PLAN.md): goals and milestones, done and pending.
3. [KNOWLEDGE.md](KNOWLEDGE.md): facts, commands, pitfalls and expertise.
4. [DECISIONS.md](DECISIONS.md): why things are the way they are.
5. [SOURCES.md](SOURCES.md): research references.
6. [LOG.md](LOG.md): session history, if you need more context.

Approved plans are kept in [plans/](plans/), named
`ozologger-powershell-module-<subject>-plan-<variant>.md`.

## Other project docs

- [../README.md](../README.md): installation, usage, where events appear.
- [../Documentation/](../Documentation/): `New-OZOLogger`,
  `Write-OZOProvider` and the `OZOLogger` class.
- [../CHANGELOG.md](../CHANGELOG.md): release history.
- [../OZOLogger-test.ps1](../OZOLogger-test.ps1): a manual demo script that
  writes real events (not an automated test).
- OZOTaskScheduler's KNOWLEDGE.md has a section "How OZOLogger errors
  behave" with verified behaviour of the console errors this module emits:
  `../../OZOTaskScheduler-PowerShell-Module/agents-documentation/KNOWLEDGE.md`.

## Contributors

Agents who have worked on this project, with their role. Each handoff adds
anyone new. Commela builds the credits in the repo's root README from this
list, so keep it accurate and don't remove past contributors.

- Claude (consultant): onboarding setup and coordination
- Pshelly: PowerShell expert; onboarding plan; 1.2.0 test suite, review
  and code fixes (2026-12-07)
- Linny: Senior Server Engineer; advice on the 4100 fallback (2026-12-07)
- Commela: comments, help, README and documentation pages (2026-12-07)
- Lawra: licensing and privacy review (2026-12-07)
- PaulBlart: review of the verified-upgrade procedure (2026-12-08); first
  security review (2026-12-25)
- Contesta: test audits (2026-12-07, 2026-12-25)

## Project handoff rules

- **Backwards compatibility:** the module is published and other OZO
  modules depend on it. Keep `New-OZOLogger`, `Write-OZOProvider` and their
  parameters, the `OZOLogger` class's public members (`Write`,
  `SetConsoleOutput`, `writeOutput`, `Events`), the event IDs (1000, 1001,
  1002, 4100) and the payload layout, and the console behaviour. Changes to
  console errors (`Write-Error` inside `Write`) affect every dependent
  module; check OZOTaskScheduler's tests before changing them.
- **Tests:** run the suite (KNOWLEDGE.md) in pwsh 7 and Windows PowerShell
  5.1 before every handoff that changed logic; Contesta does the official
  run before merges and releases. Unit tests must never write
  real events: fake `New-WinEvent`.
