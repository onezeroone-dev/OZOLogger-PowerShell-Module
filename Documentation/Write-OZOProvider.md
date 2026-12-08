# Write-OZOProvider

Module: [OZOLogger](../README.md)

Writes a message to the Windows Event Log.

## Syntax

### Default (Default)

```Syntax
Write-OZOProvider
    [-Message] <String>
    [[-Level] <String>]
    [-WriteToConsole]
    [<CommonParameters>]
```

## Description

The `Write-OZOProvider` function writes one message to the Windows Event Log at the level you choose. Each event names the calling script as its source, or `Command-line input:` when the function is called from the command line. It's a one-line alternative to [New-OZOLogger](New-OZOLogger.md) for scripts that don't need an `Events` list. By default, it writes nothing to the console.

When the One Zero One provider is installed, the event goes to the `One Zero One/Operational` log as event 1000 (Success and Information), 1001 (Warning) or 1002 (Error). Otherwise it goes to the `Microsoft-Windows-PowerShell/Operational` log as event 4100, always at level Information. See [Where events go](../README.md#where-events-go).

## Examples

### Example 1: Write a Success event

```powershell
Write-OZOProvider -Message "The backup finished." -Level "Success"
```

This command writes a Success event, which is event 1000 when the One Zero One provider is installed.

### Example 2: Pass the message and level by position

```powershell
Write-OZOProvider "The disk is nearly full." "Warning"
```

This command passes the message and the level by position: `Message` is first and `Level` is second.

### Example 3: Write an error to the event log and the console

```powershell
Write-OZOProvider -Message "The backup failed." -Level "Error" -WriteToConsole
```

This command writes an Error event and, in a user-interactive session, also writes the message as a PowerShell error.

### Example 4: Show the install hint and write failures

```powershell
Write-OZOProvider -Message "Testing the event log." -Verbose
```

This command writes an Information event and shows the install hint, or any failure to write the event, in the verbose stream.

## Parameters

### -Level

Specifies the level of the event: Success, Information, Warning or Error. Any other value is written as Information. The default is Information.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | Information |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 1 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Message

Specifies the message to write. A message over 30,000 characters is truncated in the event and ends in ` [truncated]`.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 0 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -WriteToConsole

Writes the message to the console as well as to the event log, when the session is user-interactive.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### None

This function returns no output.

## Notes

- `Message` is the first positional parameter and `Level` is the second; these positions are part of the module's public interface and won't change.
- With `WriteToConsole`, Error messages are written with `Write-Error`. `-ErrorAction` on this function acts on that error, as does the global `$ErrorActionPreference`. See [Console output and errors](../README.md#console-output-and-errors).
- The install hint (when the One Zero One provider is missing) and any failure to write an event are reported only in the verbose stream; use `-Verbose` to see them. A failure to write an event never stops the caller.

## Related Links

- [New-OZOLogger](New-OZOLogger.md)
- [OZOLogger class](OZOLogger%20Class.md)
- [New-WinEvent](https://learn.microsoft.com/powershell/module/microsoft.powershell.diagnostics/new-winevent)
