# OZOLogger class

Module: [OZOLogger](../README.md)

Writes messages to the Windows Event Log and the console, and keeps a list of them.

## Definition

```powershell
class OZOLogger
```

[New-OZOLogger](New-OZOLogger.md) returns an `OZOLogger` object that names the calling script as the source of its events. `Import-Module` doesn't make PowerShell classes available to the caller, so use `New-OZOLogger` rather than creating the object directly.

## Examples

### Example 1: Write events and list them

```powershell
$ozoLogger = New-OZOLogger
$ozoLogger.SetConsoleOutput("off")
$ozoLogger.Write("The backup started.","Information")
$ozoLogger.Write("The disk is nearly full.","Warning")
$ozoLogger.Events
```

```Output
Level       Message
-----       -------
Information The backup started.
Warning     The disk is nearly full.
```

This example turns console output off, writes two events, and lists them.

## Remarks

- `Write` writes the event first, then adds it to `Events`, then writes it to the console if console output is on and the session is user-interactive (`[Environment]::UserInteractive` is true).
- When the One Zero One provider is installed, `Write` uses the `One Zero One/Operational` log: event 1000 for Success and Information, 1001 for Warning and 1002 for Error. When the provider is missing, or an event can't be written to it, `Write` uses event 4100 in the `Microsoft-Windows-PowerShell/Operational` log, always at level Information. See [Where events go](../README.md#where-events-go).
- A message over 30,000 characters is truncated in the event and ends in ` [truncated]`. `Events` and the console keep the full message.
- If no event can be written at all, `Write` reports it in the verbose stream and carries on; it never stops the caller for that reason.
- On the console, Error messages are written with `Write-Error`. Because `Write` is a class method, that error follows only the global `$ErrorActionPreference`: `-ErrorAction` on the calling function and a local `$ErrorActionPreference` don't act on it, and a global `$ErrorActionPreference` of `Stop` makes it stop the caller. Redirection such as `2>$null` hides it.
- The install hint and write failures go only to the verbose stream, and a caller's own `-Verbose` doesn't reach `Write`. To see them, set `$global:VerbosePreference = "Continue"`.

## Constructors

| Name | Description |
|------|-------------|
| `OZOLogger(Object)` | Creates a logger that uses the given text as the source of its events. `New-OZOLogger` passes the calling script's name and a colon, or `Command-line input:`. |

## Properties

| Name | Type | Description |
|------|------|-------------|
| `Events` | List[PSCustomObject] | Every message the object has written, in order, each with a `Level` (Success, Information, Warning or Error) and the full `Message`. |
| `scriptName` | String | (Hidden) The source written with each event. |
| `writeOutput` | Boolean | True if messages are written to the console in a user-interactive session. The default is True. |

## Methods

| Name | Description |
|------|-------------|
| `SetConsoleOutput(String)` | Turns console output on (`"on"`) or off (`"off"`). Any other value turns it on. |
| `Write(String, String)` | Writes a message (the first argument) at a level (the second argument): Success, Information, Warning or Error. Any other level is written as Information. |

## Related Links

- [New-OZOLogger](New-OZOLogger.md)
- [Write-OZOProvider](Write-OZOProvider.md)
