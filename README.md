# OZOLogger

OZOLogger is a PowerShell module that gives scripts a simple way to write to the Windows Event Log, and optionally to the console. It's aimed at Windows administrators and script authors who want their scripts' messages in one place that Event Viewer, log forwarding and monitoring tools can read. Many One Zero One modules and scripts use it for their logging.

## Prerequisites

- Windows. The module writes to the Windows Event Log, so it doesn't work on Linux or macOS.
- Windows PowerShell 5.1 or PowerShell 7. The unit tests are run in both.
- Optional, but recommended: the _One Zero One_ event provider, installed by the [OZO Windows Event Log Provider Setup](https://github.com/onezeroone-dev/OZO-Windows-Event-Log-Provider-Setup) script. Without it, events still reach the event log, but with less detail; see [Where events go](#where-events-go).

## Installation

The module is published to the [PowerShell Gallery](https://learn.microsoft.com/powershell/gallery/overview). In an elevated (Administrator) PowerShell session, run:

```powershell
Install-Module -Name OZOLogger
Import-Module -Name OZOLogger
```

To install the _One Zero One_ provider, run this in an elevated session:

```powershell
Install-Script -Name ozo-windows-event-log-provider-setup
ozo-windows-event-log-provider-setup
```

Upgrading from version 1.1.0 or earlier, which was signed with an older code-signing certificate, needs an extra step: follow [Verified upgrade across the code-signing certificate change](Documentation/Verified-Upgrade.md). The [upgrading notes in the change log](CHANGELOG.md#upgrading-from-version-110-or-earlier) explain why.

## Getting started

For a single message, use `Write-OZOProvider`:

```powershell
Write-OZOProvider -Message "The backup finished." -Level "Success"
```

For several messages, or to control console output and keep a list of what was logged, create an `OZOLogger` object with `New-OZOLogger` and call its `Write` method:

```powershell
$ozoLogger = New-OZOLogger
$ozoLogger.Write("The backup started.","Information")
$ozoLogger.Write("The disk is nearly full.","Warning")
```

The levels are _Success_, _Information_, _Warning_ and _Error_. Any other level is written as _Information_.

## Functions

| Function | Description |
|----------|-------------|
| [New-OZOLogger](Documentation/New-OZOLogger.md) | Creates an OZOLogger object for writing events to the Windows Event Log. |
| [Write-OZOProvider](Documentation/Write-OZOProvider.md) | Writes a message to the Windows Event Log. |

## Classes

`New-OZOLogger` returns this object.

| Class | Description |
|-------|-------------|
| [OZOLogger](Documentation/OZOLogger%20Class.md) | Writes messages to the Windows Event Log and the console, and keeps a list of them. |

## Where events go

### With the One Zero One provider

When the _One Zero One_ provider is installed, events go to the `One Zero One/Operational` log. In Event Viewer, it's under **Applications and Services Logs > One Zero One > Operational**.

| Level | Event ID | Event level |
|-------|----------|-------------|
| Success | 1000 | Information |
| Information | 1000 | Information |
| Warning | 1001 | Warning |
| Error | 1002 | Error |

The event's message is the source followed by your message, for example `Backup.ps1:The backup finished.`. The source is the name of the calling script and a colon, or `Command-line input:` when the function is called from the command line.

### Without the provider (fallback)

When the provider isn't installed, or an event can't be written to it, the event goes to the `Microsoft-Windows-PowerShell/Operational` log as event 4100. In Event Viewer, it's under **Applications and Services Logs > Microsoft > Windows > PowerShell > Operational**.

Event Viewer shows a fallback event in this order:

- your message, first
- **Context:** the source, as described above, for example `Backup.ps1:`
- **User Data:** always `Script output.`, which marks the event as coming from OZOLogger

A fallback event is always at level _Information_, whatever level you asked for, so warnings and errors can't be told apart by level there. Install the provider if your monitoring depends on levels.

The module checks for the provider once each time it's imported. If you install the provider during a session, run `Import-Module -Name OZOLogger -Force`, or start a new session, before OZOLogger uses it.

### Filtering events

To build an Event Viewer custom view or a Windows Event Forwarding subscription, use one of these XPath filters.

Events written through the _One Zero One_ provider, from the `One Zero One/Operational` log:

```xml
*[System[Provider[@Name='One Zero One'] and (EventID=1000 or EventID=1001 or EventID=1002)]]
```

OZOLogger's fallback events, from the `Microsoft-Windows-PowerShell/Operational` log:

```xml
*[System[Provider[@Name='Microsoft-Windows-PowerShell'] and EventID=4100] and EventData[Data[@Name='UserData']='Script output.']]
```

The second filter has matched OZOLogger's fallback events since version 1.1.0, and keeps matching them.

#### Telling genuine events from forged ones

Any signed-in user, and sandboxed apps (AppContainer processes), can write events to both of these logs without OZOLogger, so an event that matches these filters and names an OZO script may be forged. The module can't prevent this; it's how these Windows logs work.

The fields to check are the event's user (`Security/@UserID`, the **User** column in Event Viewer) and its process ID (`Execution/@ProcessID`). Windows fills them in from the account and process that wrote the event, not from the message. They tell a genuine event from a forged one only when the script runs as a different account from the person who might forge it, such as SYSTEM or a service account; an event written by a script running as the signed-in user looks the same as one that user forged.

For scheduled tasks and other scripts that run as SYSTEM, this filter shows only events written by the SYSTEM account (security identifier `S-1-5-18`):

```xml
*[System[Provider[@Name='One Zero One'] and (EventID=1000 or EventID=1001 or EventID=1002) and Security[@UserID='S-1-5-18']]]
```

These are operational records, not a tamper-proof audit trail. Where you depend on them for troubleshooting or monitoring, forward them to a central collector with [Windows Event Forwarding](https://learn.microsoft.com/windows/security/operating-system-security/device-management/use-windows-event-forwarding-to-assist-in-intrusion-detection). A copy already forwarded stays on the collector even if the log on the computer fills up and its older events are overwritten; forged events are forwarded too, so check the user there as well.

When Windows displays an event, for example on Event Viewer's **General** tab, it replaces `%1`, `%2` and `%%` followed by a number in the message with other text; the stored event data is unchanged. If a message includes text from elsewhere, such as a file name or display name, check the event's XML on the **Details** tab before relying on what it says.

### Long messages

An event can hold only about 64 KB, so a message over 30,000 characters is cut short in the event and ends in ` [truncated]`. The console and the `OZOLogger` object's `Events` list keep the full message.

### What not to log

Don't log passwords, keys, tokens or other secrets. Log only the personal data a message needs, such as a user name, user principal name (UPN) or profile path, because these logs are widely readable. By default, both the `One Zero One/Operational` and `Microsoft-Windows-PowerShell/Operational` logs can be read by:

- anyone signed in to the computer interactively
- services
- scheduled tasks
- members of the Event Log Readers group

Group Policy can change these defaults. Each event also records the account that ran the script.

Logs are often forwarded to central log servers, where they may be kept longer than on the computer, so check that your organisation's retention and privacy rules cover them.

## Console output and errors

An `OZOLogger` object writes each message to the console as well, but only in a user-interactive session (when `[Environment]::UserInteractive` is true, as in a console window), and only while console output is on. To turn it off, call `SetConsoleOutput("off")`. `Write-OZOProvider` writes to the console only when you use its `WriteToConsole` parameter.

| Level | Console output |
|-------|----------------|
| Success | The message, in green |
| Information | The message |
| Warning | A PowerShell warning (`Write-Warning`) |
| Error | A PowerShell error (`Write-Error`) |

The error from an `OZOLogger` object's `Write` method comes from a class method, so it follows only the global `$ErrorActionPreference`. `-ErrorAction`, `-ErrorVariable` and a local `$ErrorActionPreference` in the calling function don't act on it; redirection such as `2>$null` does hide it. If `$ErrorActionPreference` is set to `Stop` in the global scope, the error stops the caller. `Write-OZOProvider` is a function, so its own `-ErrorAction` parameter does act on the error it writes.

### Seeing the install hint and write failures

When the provider is missing, OZOLogger gives an install hint once per import. If an event can't be written at all, OZOLogger reports it and carries on, so logging never stops your script. Both messages go only to the verbose stream:

- `Write-OZOProvider -Verbose` shows them.
- A caller's own `-Verbose` doesn't reach an `OZOLogger` object's `Write` method. To see them there, set `$global:VerbosePreference = "Continue"`.

## Running the tests

The unit tests are in the `Tests` folder and use [Pester](https://pester.dev) 5.5 or later. They replace the event log with test doubles, so they never write real events. From the repository root, in a session that isn't elevated, run them in both PowerShell 7 and Windows PowerShell 5.1:

```powershell
pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
```

The script exits with 0 only when every test passes. It refuses to run in an elevated session, and fails the run if any test event reached a real event log. Add `-Output Detailed` to list every test. To install Pester, run `Install-Module -Name Pester -Scope CurrentUser -Force -SkipPublisherCheck`; `-Force` is needed beside the Pester 3.4.0 that comes with Windows.

To check the code with [PSScriptAnalyzer](https://learn.microsoft.com/powershell/utility-modules/psscriptanalyzer/overview), run:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Settings .\PSScriptAnalyzerSettings.psd1
```

`OZOLogger-test.ps1`, in the repository root, isn't an automated test. It's a manual demonstration that writes **real events** to the event log of the computer it runs on, so run it only on a test computer or virtual machine.

## Changelog

See [CHANGELOG.md](CHANGELOG.md).

## License

Copyright (C) 2024-2026 Andy Lievertz.

This module is free software, released under the [GNU General Public License, version 3 only (GPL-3.0-only)](LICENSE). It comes with no warranty, to the extent permitted by law; see sections 15 and 16 of the licence. Version 1.2.2 is the first release under version 3; versions 1.2.1 and earlier were released under version 2 of the licence, and keep the licence they shipped with.

## Trademarks

Microsoft, Windows and PowerShell are trademarks of the Microsoft group of companies. Claude and Claude Code are trademarks of Anthropic. This project isn't affiliated with, sponsored by or endorsed by either organisation; their names are used only to identify the software that the module works with or was built with.

## Security

To report a security problem, see [SECURITY.md](SECURITY.md).

## Acknowledgements

The maintainer wrote versions 1.0.0 to 1.1.1 of this module. Version 1.2.0 and later were developed with Claude (Anthropic) through Claude Code. The maintainer directed and reviewed that work and remains responsible for the whole module.
