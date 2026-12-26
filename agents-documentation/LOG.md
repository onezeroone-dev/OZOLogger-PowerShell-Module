# Session log

Newest first. Use 3–6 lines per session.

## 2026-12-26 (released v1.2.2)

- Squash-merged PR #8 (merge `09523a1`); release https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/releases/tag/v1.2.2; `development` rebuilt from `main`. Lawra: fit to release. The human published it the same day; **On the PowerShell Gallery, signed and verified 2026-12-26 (the consultant, the public procedure from `Documentation/Verified-Upgrade.md` on `Save-Module -RequiredVersion 1.2.2`, 5.1, exit 0: every row Pass, manifest and module signed by `19427FB7...529D`; each signed file without its signature block, and `LICENSE`, equal to `git archive` of `v1.2.2`). The publishing tool's own `-VerifyOnly` wasn't run by the consultant.

## 2026-12-26 (1.2.2 built: GPL-3.0-only)

Agents: the consultant, Pshelly (licence switch, version, tests), Contesta (audit).
- The human: release a GPL-3.0-only OZOLogger before the OZO Lab scripts that pin it (D7). Version 1.2.2.
- Pshelly: LICENSE (both copies), psm1 header, manifest, README, CHANGELOG row, six licence tests; suite 130 to 136. gnu.org unreachable; LICENSE taken from OZOFiles and checked by hash.
- Contesta: green and sound; psm1 differs from 1.2.1's branch state only in header comments; 38/47 mutants killed, four low gaps (STATUS). Not released.

## 2026-12-25 (overnight security review and test gap)

Agents: the consultant, PaulBlart (security review), Pshelly (I1 fix, MB1 test), Commela (README note, comments), Lawra (wording), Contesta (audit).
- PaulBlart: no critical/high/medium; L1-L4 Low (forging Verified), I1-I8 Info. Review file SECURITY-REVIEW-2026-12-25.md.
- Pshelly fixed I1 (surrogate split at truncation) with tests failing on 1.2.1 in both hosts; added Contesta's 30,001-character boundary test.
- Contesta: Green and sound, 129 then 130 passed, 5.1 and 7, exit 0. Mutants MI1-MI7 (drop the decrement, index +1/-2, IsLowSurrogate, IsSurrogate, always decrement, decrement by 2) all killed; MB1 (`-gt ($Limit + 1)`) survived, then killed by the new test. Details: TEST-AUDIT-2026-12-07.md, "Rerun 2026-12-25".
- README: "Telling genuine events from forged ones" (Commela, Lawra's rewording applied). Stray tag v.1.0.2 found to be the tag of the "Version 1.0.2" release: not touched.

## 2026-12-19 (README credit: Claude only)

Agents: the consultant, Commela (README edit), Lawra (wording review).
- Acknowledgements in the root README now credits Claude (Anthropic) and Claude Code only,
  not individual agents (the human's decision; wording rules in Orchestrator
  `claude/agents/commela.md`). Contributors below stays the internal record.
- Documentation only; no tests run. Before a release, check the credit's versions
  ("Version N was" versus "and later") still match.

## 2026-12-08 (release v1.2.1)

- Agents: consultant
- Republish release: version bump, CHANGELOG row, Verified-Upgrade page updated with the OZO 1.9.0 pin (shared copy). No code change; unit suite passed in pwsh 7.6 and 5.1 (consultant run; Contesta skipped with the human's approval, no code change).
- PR #7 squash-merged as 44e9551; released https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/releases/tag/v1.2.1. Immutable releases are on (the human). Next: the human publishes with OZO-Publish-PowerShell 2.0.0.

## 2026-12-08 (verified upgrade docs)

- Agents: consultant, Pshelly, PaulBlart, Commela
- Replaced the unsafe CHANGELOG upgrade steps with a tested, reviewed
  `Documentation/Verified-Upgrade.md` (thumbprints, every file, dependencies,
  installs exactly the checked files). Suite unchanged and passing.

## 2026-12-08 (published)

- Agents: consultant
- The human signed and published 1.2.0 to the PowerShell Gallery;
  `Find-Module OZOLogger` confirms 1.2.0.

## 2026-12-07 (release)

- Agents: consultant
- Merged PR #6 (squash) and released v1.2.0:
  https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/releases/tag/v1.2.0
  `development` rebuilt from `main`. Next: the human signs and publishes.

## 2026-12-07

- Agents: consultant, Pshelly, Linny, Commela, Lawra, Contesta
- Pshelly built the Pester suite and reviewed the code; the human approved
  the fix list (D3), the 4100 fallback design after Linny's advice (D5) and
  UTF-8 manifests (D4). Found why v1.1.1 never reached the Gallery (D2).
- Commela rewrote help, README and docs; Lawra cleared the notices with
  nits (fixed); Contesta: Green and sound, 126/126 in both editions.
- Added `.gitattributes`; private vulnerability reporting turned on by the
  human. 1.2.0 ready for merge-release.

## 2026-12-04

- Agents: consultant, Pshelly
- Onboarding: Pshelly read the module, docs and demo script, ran
  PSScriptAnalyzer (1 warning), and confirmed with `New-WinEvent` faked that
  `Write-OZOProvider` logs `OZOLogger.psm1:` as the source. No automated
  tests exist; manifest (1.1.0) and CHANGELOG (1.1.1) disagree.
- Created `agents-documentation/` and the onboarding plan; added the agent
  documentation pointer to the repo-root `CLAUDE.md`. No code or project
  docs changed.
