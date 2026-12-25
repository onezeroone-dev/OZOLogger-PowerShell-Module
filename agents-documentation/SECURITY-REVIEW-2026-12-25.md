# Security review: OZOLogger PowerShell Module (2026-12-25)

Reviewer: PaulBlart. Branch `development` at `8ffbe41` (module 1.2.1, the
code released on GitHub and the PowerShell Gallery on 2026-12-08). Overnight
job; the human was asleep, so open questions are under
[For the human](#for-the-human). Scope as briefed by the consultant:
STATUS step 4 (event forging by any signed-in user) and a general review
(message injection, paths, ACLs, error paths, secrets, 5.1 versus 7,
signing and manifest, `SECURITY.md`, repository settings).

Labels: **Verified** (observed or tested here, with evidence) ·
**Inferred** (reasoned, not tested) · **From memory** (not re-checked
against the source today).

"Behaviour change for operators" is **yes** when the fix would change a
default, a name, console or log output, exit behaviour or the operator's
flow. Those fixes are proposals for the human, not overnight work.

## Summary

| ID | Severity | Status | Location | Finding | Behaviour change |
|---|---|---|---|---|---|
| L1 | Low | Verified (forging); Inferred (roll-over) | `OZOLogger/OZOLogger.psm1:52`, `:64`; channel ACLs; `README.md:91-122` | Any signed-in user can forge OZOLogger events in both logs, and roll the 1 MB One Zero One log over | Docs: no. Channel lock-down: yes |
| L2 | Low | Verified (One Zero One); Inferred (4100) | `OZOLogger/OZOLogger.psm1:45`, `:52`, `:136-154` | `%1`, `%2` and `%%n` in a message are expanded when the event is displayed | Yes |
| L3 | Low | Verified | `OZOLogger/OZOLogger.psm1:45`, `:52`, `:64` | A NUL character silently cuts the rest of the message from the event | Yes |
| L4 | Low | Verified | `OZOLogger/OZOLogger.psm1:52`, `:64`, `:81-87` | Newlines and terminal escape sequences pass through to the event and the console | Yes |
| I1 | Informational | Verified | `OZOLogger/OZOLogger.psm1:150` | Truncation can split a surrogate pair, leaving half a character before ` [truncated]` | No |
| I2-I8 | Informational | various | various | No file logs or created objects, contained error paths, secrets, supply chain, repository settings, the stray `v.1.0.2` tag, 5.1 versus 7 | n/a |

**No critical, high or medium findings.** Everything in this module that
an attacker could use is either a property of the Windows Event Log itself
(L1) or needs the attacker to control text that a script passes to
OZOLogger (L2 to L4). No OZO code reads OZOLogger events back and acts on
them (searched every repo under Orchestrator), so a forged or garbled event
can mislead a person or a downstream monitoring system, but can't steer an
OZO script.

**Fixable tonight (Low/Medium, no behaviour change):** only I1 (code, with
a test) and the documentation part of L1 (Commela). Everything else
changes event or console output and is a proposal for the human.

## Threat model (short)

- **What's worth protecting:** the integrity of what OZO scripts record
  about what they did (accounts created, BitLocker enabled, tasks run), as
  read by administrators in Event Viewer, by Windows Event Forwarding and
  by monitoring tools; and the availability of those records.
- **Who might attack it:** a local account with an interactive, batch or
  service logon on a machine where OZO scripts run: a curious or
  disgruntled standard user on a workstation, malware running as that
  user, or an intruder covering tracks before escalating. Remote attackers
  without a logon can't reach the log at all. An administrator can already
  clear the logs, so they aren't the adversary here.
- **Entry points:** (1) writing events directly with `New-WinEvent` or the
  ETW API to the `One Zero One` or `Microsoft-Windows-PowerShell`
  providers, which needs no OZOLogger at all; (2) text that an OZO script
  passes to `Write()` or `Write-OZOProvider` and that came from somewhere
  the attacker controls (a file name, an AD attribute, a display name, a
  registry value).
- **What the module runs as:** whatever account the calling script runs
  as. The module needs no elevation, creates no files, registry keys, event
  sources or channels, and opens no network connections.

## Findings

### L1 (Low): any signed-in user can forge OZOLogger events, and roll the One Zero One log over (STATUS step 4)

- **Where:** the events written at `OZOLogger/OZOLogger.psm1:52` (One Zero
  One provider, events 1000 to 1002) and `:64` (the
  Microsoft-Windows-PowerShell 4100 fallback with `Script output.`); the
  channel definitions; the filtering advice in `README.md:91-122`.
- **Weakness:** CWE-345 (Insufficient Verification of Data Authenticity);
  roll-over is CWE-400 (Uncontrolled Resource Consumption) leading to loss
  of audit records.
- **Evidence:**
  - `wevtutil gl "One Zero One/Operational"` and
    `wevtutil gl "Microsoft-Windows-PowerShell/Operational"` on
    ZA-XPS-8940: both `isolation: Application`, channel ACL
    `(A;;0x3;;;IU)(A;;0x3;;;SU)(A;;0x3;;;S-1-5-3)(A;;0x3;;;S-1-5-33)` (read
    and write for interactive, service, batch and write-restricted logons)
    plus `(A;;0x2;;;S-1-15-2-1)` (write for ALL APPLICATION PACKAGES, that
    is, AppContainer processes). One Zero One: `maxSize: 1052672`,
    `retention: false` (overwrite). **Verified** (read-only).
  - From an unelevated PowerShell 7.6.11 session (Medium integrity,
    `BUILTIN\Administrators` deny-only, so access came through `IU`, as it
    would for a standard user), without the module:
    `New-WinEvent -ProviderName 'One Zero One' -Id 1002 -Payload 'ozo-forge-demo.ps1:', '<marker> Forged error level.'`
    and
    `New-WinEvent -ProviderName 'Microsoft-Windows-PowerShell' -Id 4100 -Payload 'ozo-forge-demo.ps1:', 'Script output.', '<marker> Forged fallback.'`.
    Both were accepted: an Error-level 1002 with an arbitrary `Source`, and
    a 4100 that matches the README's fallback XPath filter exactly.
    **Verified** (records 2615 in One Zero One/Operational and 1538931 in
    PowerShell/Operational; marked "PaulBlart security review repro
    2026-12-25, harmless test event").
  - **What the attacker can't forge:** each record's
    `<Security UserID=...>` (the writer's SID; here the human's own
    account SID) and `<Execution ProcessID=...>`. **Verified** that they
    are filled in from the writing process. That a writer can't choose
    them is **Inferred**: neither `New-WinEvent` nor ETW's `EventWrite`
    family takes a SID, so faking SYSTEM's SID would need a SYSTEM token,
    which would make forgery pointless.
  - Microsoft documents that with `isolation` Application or System "the
    access descriptor controls read access to the file (the write
    permissions are ignored)"; only Custom isolation makes the ACL control
    writes, and it costs one of 64 system-wide ETW sessions
    (https://learn.microsoft.com/en-us/windows/win32/wes/eventmanifestschema-channeltype-complextype).
    So removing write from `IU` with `wevtutil sl /ca:` or Group Policy's
    channel access setting would **not** stop forging on these channels.
    **Verified** against the documentation; not tested (needs admin).
  - Roll-over: the One Zero One log is 1 MB with overwrite, so a loop of
    some thousands of junk events from any user pushes every genuine event
    out in seconds. **Inferred**; I didn't flood the human's log.
    OZO-Windows-Event-Log-Provider-Setup now sets a 20 MB minimum
    (`LogMinimumSizeBytes = [Int64]20971520`, its script line 373), yet
    this workstation's channel is still 1 MB, so the provider here was set
    up by an earlier version (for the human, below). PowerShell/Operational
    is 15 MB here and can be rolled the same way, by anyone, with or
    without OZOLogger.
- **Attack path:** a standard user on a machine where OZO scripts run
  writes "ozo-ad-windows-enable-bitlocker.ps1: BitLocker enabled, recovery
  key backed up" (or "Process complete.") as event 1000, or a run of 1002
  errors that send an administrator chasing a non-existent fault; or writes
  1 MB of noise to push out the genuine record of what a script did. Both
  log trees look the same in Event Viewer and in a forwarded collector
  unless someone checks the User column or the process ID.
- **Who and what they gain:** any local logon; misleading an administrator
  or a monitoring rule, or hiding the record of an action. They gain no
  privilege and can't change what any OZO script does.
- **Why Low:** forging is available to every local user on every
  Application-isolated log on Windows, not something OZOLogger adds; the
  logs are operational diagnostics, not a security audit trail; no OZO
  code trusts the events; and the writer's SID and process ID, which the
  attacker can't fake, separate a forged event from one written by a
  script running as SYSTEM or a service account. It's the same risk, at
  the same rating, as OZO-Windows-Event-Log-Provider-Setup's L4
  (2026-12-12), which recorded the standard-user write as Inferred; it is
  now Verified.
- **What's fixable inside this module:** nothing that stops forging. The
  attacker doesn't need OZOLogger, so any check or signature inside it is
  bypassed by calling `New-WinEvent` directly. Signing messages (an HMAC)
  would need a key the attacker can't read, but every account that runs an
  OZO script would hold it; not worth the friction.
- **Recommended fix (in order of value):**
  1. **Documentation, no behaviour change (Commela, tonight):** in
     README "Filtering events" (`README.md:91`) and "What not to log",
     say plainly that any signed-in user can write events that look like
     OZOLogger's in both logs, and that the trustworthy fields are the
     event's user (`Security/@UserID`) and process ID. Give a filter for
     scripts that run as SYSTEM, for example
     `*[System[Provider[@Name='One Zero One'] and Security[@UserID='S-1-5-18']]]`,
     and suggest forwarding the logs (Windows Event Forwarding) where they
     matter, because a forwarded copy can't be rolled over from the
     machine. Lawra's line already in REVIEW-2026-12-07 ("a
     monitoring-integrity question") supports this.
  2. **Provider side, a proposal for the human (not this repo):** Custom
     isolation on `One Zero One/Operational` with a write ACL limited to
     SYSTEM, administrators and service logons, in
     OZO-Windows-Event-Log-Provider-Setup's manifest. Behaviour change:
     **yes**, and a large one: OZO scripts run by standard users could no
     longer write there. Whether such a write throws (so OZOLogger falls
     back to the still-forgeable 4100) or is silently dropped like a write
     to a disabled channel is **untested**; if it is dropped, those events
     are lost. It also uses one of 64 ETW sessions. I don't recommend it
     unless the human wants this log to be an audit trail.
  3. **Size:** make sure machines run the current provider setup
     (20 MB minimum), which raises the cost of roll-over from seconds to
     a noticeable flood. No change in this repo.
- **Behaviour change for operators:** documentation (1): **no**. Channel
  lock-down (2): **yes**. Size (3): no change here.

### L2 (Low): `%1`, `%2` and `%%n` in a message are expanded when the event is displayed

- **Where:** the message goes into the event unchanged
  (`OZOLogger/OZOLogger.psm1:45` then `:52`; `ConvertTo-OZOLoggerEventMessage`
  at `:136-154` only truncates). The One Zero One message template is
  `%1%r%2` (OZO-Windows-Event-Log-Provider-Setup, `ozo-messages.man`).
- **Weakness:** CWE-134 (Use of Externally-Controlled Format String), in
  its display-only form; CWE-117 (Improper Output Neutralization for Logs).
- **Evidence:** `Write-OZOProvider -Message '... PctPct5=[%%5] Pct1=[%1] ...' -Level Warning`
  through the repo copy of the module. The stored `EventData` value is
  correct (`[%%5]`, `[%1]`), but the displayed message
  (`$event.Message`, which is what Event Viewer's General tab and
  `wevtutil qe /f:text` show) reads `PctPct5=[Access is denied. ]` and
  `Pct1=[Command-line input:]`: Windows formats insertion strings again,
  replacing `%n` with the event's own fields and `%%n` with Windows
  message n. **Verified** on the One Zero One provider (record 2616). The
  4100 fallback's template also uses insertion strings, so the same is
  **Inferred** there, not tested.
- **Attack path:** an OZO script logs a value the attacker controls (a
  file name, an AD display name, a computer description) containing
  `%%5` or `%1`. The event as displayed then says something the script
  didn't write. Harmless text such as "100%1 complete" is unlikely, but a
  path like `C:\%1\` is not.
- **Impact:** confusion in the displayed text only; the stored data, XML
  views and forwarded `EventData` are correct. Nothing executes.
- **Untested, worth a lab check:** a message containing `%2` (the message
  field referring to itself). I didn't try it on the human's workstation,
  because formatting happens in the Event Log service and I couldn't rule
  out a loop. Linny or Pshelly can try it on the AD lab client.
- **Recommended fix:** none tonight. For a later version, either document
  that `%` sequences in messages may be expanded on display (Commela, no
  behaviour change), or neutralise them before writing (for example,
  insert a zero-width character after each `%`), which changes stored
  event text: **proposal for the human**, ideally with the other text
  changes below, in 2.0.0 or behind an opt-in.
- **Behaviour change for operators:** **yes** (for the code fix);
  documentation only: no.

### L3 (Low): a NUL character silently cuts the rest of the message from the event

- **Where:** `OZOLogger/OZOLogger.psm1:45`, `:52`, `:64`.
- **Weakness:** CWE-158 (Improper Neutralization of Null Byte or NUL
  Character); CWE-223 (Omission of Security-relevant Information).
- **Evidence:** the same test message contained
  `NUL=[visible<NUL>hidden] ESC=[...]`; the stored event ends at
  `NUL=[visible`, and everything after it is missing from both the
  `EventData` and the displayed message (record 2616). The object's
  `Events` list and the console keep the full message. **Verified**
  (PowerShell 7.6.11; 5.1 not tried, though the cut is made by ETW's
  null-terminated strings, so the same is **Inferred**).
- **Attack path:** an attacker who controls the start of a value that a
  script logs (for example, a file or registry value name) puts a NUL in
  it, and the part of the line after it, which might hold the action taken
  or the account affected, never reaches the log.
- **Recommended fix:** replace NUL in the event copy only with a visible
  marker (for example `\0` or U+2400), as the 30,000-character truncation
  already does for length, with a test that fails on the old code.
  **Proposal for the human**: it changes event text for any message with a
  NUL, which today loses data, so I expect an easy yes.
- **Behaviour change for operators:** **yes** (event text for messages
  containing NUL).

### L4 (Low): newlines and terminal escape sequences pass through to the event and the console

- **Where:** event writes at `OZOLogger/OZOLogger.psm1:52`, `:64`; console
  writes at `:81-87`.
- **Weakness:** CWE-117 (Improper Output Neutralization for Logs); CWE-150
  (Improper Neutralization of Escape, Meta, or Control Sequences).
- **Evidence:**
  - A message containing `<CRLF>ozo-forge-demo.ps1:<CRLF>Fake second entry.`
    displays as three lines, the second looking like a new source line
    (record 2616). **Verified.**
  - `New-WinEvent` with ESC, 0x01 and 0x08 in the message: stored raw;
    `wevtutil qe "One Zero One/Operational" /c:1 /rd:true /f:text` sent
    the raw ESC sequences to the terminal, which acted on them (the
    `ESC[31m` colour codes vanished from the visible text). **Verified**
    (record 2617). So escape sequences can hide or overwrite text when a
    defender reads events in a terminal. The module's own console output
    (`Write-Host`, `Write-Warning`, `Write-Error` of `$Message`) passes
    them through the same way: **Inferred** from the code.
- **Attack path:** an attacker-controlled value logged by a script adds a
  fake line to the displayed message, or hides part of it from someone
  reading in a terminal.
- **Why Low, and why I don't recommend a broad fix:** the `Source` field
  is separate in the event data, so XML and forwarded consumers aren't
  misled by a fake line, and multi-line messages are a legitimate,
  common use that operators rely on. Stripping newlines would be friction
  without a matching threat.
- **Recommended fix:** keep CR, LF and TAB. Optionally, in 2.0.0 or behind
  an opt-in, replace other C0 control characters (including ESC) with
  visible markers in the event copy and the console. **Proposal for the
  human**, together with L2 and L3.
- **Behaviour change for operators:** **yes**.

## Informational

### I1: truncation can split a surrogate pair

- **Where:** `OZOLogger/OZOLogger.psm1:150`
  (`$Message.Substring(0, ($Limit - $Suffix.Length))`).
- **Evidence:** a 30,000+ character message with an emoji (U+1F600)
  starting at index 29,987 comes back with a lone high surrogate (0xD83D)
  before ` [truncated]`. **Verified** by calling the private function in
  the module scope (PowerShell 7.6.11).
- **Impact:** a broken half-character (shown as a replacement character)
  at the cut. Not exploitable; a correctness item.
- **Recommended fix (Pshelly, may be done tonight):** if the last kept
  character is a high surrogate, cut one character earlier, so the
  result is still at most 30,000 characters and still ends in
  ` [truncated]`. Test: the emoji case above must not end with a lone
  surrogate (fails on the old code). Run in 5.1 and 7.
- **Behaviour change for operators: no.** The event text differs only
  where it was already corrupt (one invalid half-character fewer); the
  limit, suffix, console and `Events` list are unchanged.

### I2: no file logs, paths or created objects

The module writes only events and console output. It creates no files,
folders, registry keys, event sources or channels, so there are no paths
to traverse and no ACLs to get wrong. The `Source` is the caller's own
script file name (`:211`, `:273`); a caller can pick any name, which is the
same forging property as L1, not an extra risk. **Verified** by reading.

### I3: error paths are contained and leak nothing

Both write failures are caught and reported with `Write-Verbose` and the
exception message only (`:55-58`, `:66-69`); the caller isn't stopped
(D3, D5). The provider check fails closed to "missing" (`:121-124`). No
input reaches `Invoke-Expression`, a script block or a command line. The
console `Write-Error` behaviour (S1, STATUS step 5) is a usability
question, not a security one. **Verified** by reading.

### I4: secrets

The module never logs anything of its own beyond the caller's message and
script name. The README already says not to log secrets and who can read
the logs (`README.md:113-124`). One extra exposure to note: with module
logging switched on for OZOLogger, the `-Message` binding of
`Write-OZOProvider` is recorded again in 4103 and 800 (pitfalls file,
"Module logging records each pipeline `InputObject` binding" and the
`-NuGetApiKey` entry), but those logs have the same readers, so nothing
new is exposed. A history scan (`git log --all -p` for API-key, password,
token and private-key patterns) found nothing. **Verified.** No gitleaks
or osv-scanner on this machine; the module has no dependencies to audit.

### I5: supply chain and signing

- Installed Gallery copy 1.2.1 (`C:\Program Files\WindowsPowerShell\Modules\OZOLogger\1.2.1`):
  `OZOLogger.psd1` and `OZOLogger.psm1` both `Valid`, signer thumbprint
  `19427FB7C35C0984D42122170FA173B9242D529D`, matching
  `Documentation/Verified-Upgrade.md`. **Verified.** The repository copy
  is unsigned by design (signed at publish).
- No `RequiredModules`, `NestedModules` empty, explicit export lists, no
  `ScriptsToProcess`: nothing extra runs on import. **Verified.**
- No CI and no `.github/` folder, so no workflow can run untrusted code
  with secrets. PSScriptAnalyzer 1.25.0 on `OZOLogger/` with the repo's
  settings: 0 findings. **Verified.**
- The README installs in an elevated session (AllUsers scope), which keeps
  the module out of folders unelevated code can change. Good.

### I6: repository settings and `SECURITY.md`

`gh api repos/onezeroone-dev/OZOLogger-PowerShell-Module` (read-only):
public; secret scanning **enabled**; push protection **enabled**; private
vulnerability reporting **enabled**; immutable releases **enabled**;
Dependabot security updates disabled (nothing to scan); `main` not
protected and no rulesets (one-person repo; the human's usual practice,
not a finding). `SECURITY.md` names private reporting and an email,
supported versions and the no-guarantee terms; fine. **Verified.**

### I7: the stray `v.1.0.2` tag is a release's tag; don't delete it

`v.1.0.2` points to `e5a9ebc` ("Corrected how the running script name is
determined (redux); v1.0.2 (#3)", 2024-12-15) and is the tag of the
GitHub release **"Version 1.0.2"** (`gh release list`). There is no
`v1.0.2` tag. Deleting `v.1.0.2` would break that release (from memory:
GitHub turns a release whose tag is deleted into a draft; not
re-checked). It predates immutable releases, so nothing stops it being
deleted or moved. Left untouched, as briefed. **Verified** (tags and
releases).

### I8: Windows PowerShell 5.1 versus PowerShell 7

The module takes the same path on both (`New-WinEvent`, no
edition-specific code). My repros ran in PowerShell 7.6.11 only; L2 to L4
happen in the Event Log service and ETW, so the same results on 5.1 are
**Inferred**.

## Accepted risks and out of scope

- **Accepted risks:** none recorded for this module before this review.
- **Out of scope:** the channel definitions and log size belong to
  OZO-Windows-Event-Log-Provider-Setup (its L4 covers the same forging
  risk); PowerShell/Operational's ACL and size belong to Windows. Rolling
  over PowerShell/Operational to erase script block logging (4104) is a
  general Windows risk, open to any user whether or not OZOLogger is
  installed.

## What I ran, read and couldn't check

- **Read in full:** `OZOLogger/OZOLogger.psm1`, `OZOLogger/OZOLogger.psd1`
  (lines 1-80, the whole active manifest), `README.md`, `SECURITY.md`,
  `CLAUDE.md`, `agents-documentation/STATUS.md`, `KNOWLEDGE.md`,
  `DECISIONS.md`; REVIEW-2026-12-07's "For a future security review";
  the event-log entries of the shared PowerShell pitfalls file;
  OZO-Windows-Event-Log-Provider-Setup's `ozo-messages.man` and its
  2026-12-12 security review's L4 (read-only).
- **Sampled:** `Documentation/Verified-Upgrade.md` (thumbprints only); the
  test file list. I didn't review the tests themselves.
- **Ran (ZA-XPS-8940, unelevated, PowerShell 7.6.11):** `wevtutil gl` on
  three channels; three harmless test events (records 2615, 2616 and 2617
  in One Zero One/Operational, 1538931 in PowerShell/Operational, all
  marked "PaulBlart security review repro 2026-12-25, harmless test
  event"); `Get-WinEvent` read-back; `wevtutil qe /f:text`; the surrogate
  check; `Get-AuthenticodeSignature`; `Invoke-ScriptAnalyzer`; `gh api`
  and `gh release list` (read-only); a history grep for secrets.
- **Couldn't check:** flooding the log (would destroy the human's genuine
  events); Custom isolation and channel ACL changes (need admin); the
  self-referring `%2` message (possible risk to the Event Log service);
  5.1 repros; a real standard-user account (I used a filtered
  administrator token, whose administrator SID is deny-only, which
  reaches the log through `IU` just as a standard user does). The test
  events stay in the logs: removing single events isn't possible, and
  clearing a log needs admin and would lose real events.

## For the human

1. **L1 decision:** accept forging as the normal property of these logs
   (my recommendation, with the README note in L1 fix 1), or ask for the
   provider's channel to be locked down (L1 fix 2), knowing it would stop
   OZO scripts run by standard users from writing there.
2. **L2 to L4 proposal:** neutralise `%` sequences, NUL and other control
   characters (not CR, LF or TAB) in event text, in 2.0.0 or behind an
   opt-in? I recommend at least the NUL fix (L3), which only stops data
   being lost.
3. **This workstation's One Zero One log is still 1 MB,** although the
   current provider setup sets 20 MB. Re-running the current
   OZO-Windows-Event-Log-Provider-Setup here (elevated) would fix it;
   that's that repo's business, not this one's.
4. **The stray tag `v.1.0.2`** is the tag of the "Version 1.0.2" GitHub
   release (I7). Deleting it would break that release. If the tidy name
   matters, a non-destructive option is to add a `v1.0.2` tag at the same
   commit and leave `v.1.0.2` in place.
5. My four test events remain in the logs on this workstation (listed
   above); they're harmless and clearly marked.

## For Pshelly

- I1 only, tonight if the consultant agrees: surrogate-safe truncation at
  `OZOLogger/OZOLogger.psm1:150`, with a test that fails on the old code,
  run in 5.1 and 7. Nothing else here is a no-behaviour-change fix.

## For Commela

- L1 fix 1: in `README.md` "Filtering events" (`:91`) and "What not to
  log" (`:113`), say that any signed-in user can write events that look
  like OZOLogger's in both logs, that the event's user and process ID are
  the fields to trust, give the SYSTEM-only XPath filter, and suggest
  forwarding where the logs matter. Optionally, a sentence that `%`
  sequences in a message may be expanded in the displayed text (L2).
  Documentation only: no test run, but check the XPath in Event Viewer if
  you change it.

## For Lawra

- Check the wording of the README note above (it must not read as a
  guarantee of log integrity in the other direction either).
- Cyber Resilience Act: OZOLogger is free software published by an
  individual with no monetisation that I could see; please confirm
  whether that keeps it outside the CRA's "commercial activity" scope, or
  whether anything about the Gallery publication changes that.

## For Linny

- On the AD lab client: the self-referring `%2` message (L2), and, if the
  human asks for L1 fix 2, whether a write denied by a Custom-isolation
  channel throws or is silently dropped.
