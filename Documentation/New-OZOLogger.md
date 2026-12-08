# New-OZOLogger

Module: [OZOLogger](../README.md)

Creates an OZOLogger object for writing events to the Windows Event Log.

## Syntax

### Default (Default)

```Syntax
New-OZOLogger
    [<CommonParameters>]
```

## Description

The `New-OZOLogger` function returns an [OZOLogger](OZOLogger%20Class.md) object. Its `Write` method writes a message to the Windows Event Log at the level you choose, adds it to the object's `Events` list and, in a user-interactive session, writes it to the console. Each event names the calling script as its source, or `Command-line input:` when the function is called from the command line.

When the One Zero One provider is installed, events go to the `One Zero One/Operational` log as event 1000 (Success and Information), 1001 (Warning) or 1002 (Error). Otherwise they go to the `Microsoft-Windows-PowerShell/Operational` log as event 4100, always at level Information. See [Where events go](../README.md#where-events-go).

## Examples

### Example 1: Write an event

```powershell
$ozoLogger = New-OZOLogger
$ozoLogger.Write("The backup finished.","Information")
```

This example creates an `OZOLogger` object and writes an Information event. In a user-interactive session, the message is also written to the console.

### Example 2: Write without console output and list the events

```powershell
$ozoLogger = New-OZOLogger
$ozoLogger.SetConsoleOutput("off")
$ozoLogger.Write("The backup failed.","Error")
$ozoLogger.Events
```

```Output
Level Message
----- -------
Error The backup failed.
```

This example turns console output off, writes an Error event, and then lists the events the object has written, with their levels and messages.

## Parameters

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### OZOLogger

This function returns an [OZOLogger](OZOLogger%20Class.md) object.

## Notes

- The `Write` method writes Error messages to the console with `Write-Error`. Because `Write` is a class method, that error follows only the global `$ErrorActionPreference`: `-ErrorAction` on the calling function and a local `$ErrorActionPreference` don't act on it, and a global `$ErrorActionPreference` of `Stop` makes it stop the caller. Redirection such as `2>$null` hides it. See [Console output and errors](../README.md#console-output-and-errors).
- The install hint (when the One Zero One provider is missing) and any failure to write an event are reported only in the verbose stream, and a caller's own `-Verbose` doesn't reach the `Write` method. To see them, set `$global:VerbosePreference = "Continue"`, or use `Write-OZOProvider -Verbose`.
- A failure to write an event never stops the caller.

## Related Links

- [OZOLogger class](OZOLogger%20Class.md)
- [Write-OZOProvider](Write-OZOProvider.md)
- [New-WinEvent](https://learn.microsoft.com/powershell/module/microsoft.powershell.diagnostics/new-winevent)
