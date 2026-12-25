# Copyright (C) 2024-2026 Andy Lievertz
# This module is free software, released under the GNU General Public License,
# version 2 only (GPL-2.0-only). It comes with no warranty, to the extent permitted
# by law; see sections 11 and 12 of the licence:
# https://www.gnu.org/licenses/old-licenses/gpl-2.0.html
# SPDX-License-Identifier: GPL-2.0-only

# Use strict mode for the whole module
Set-StrictMode -Version Latest

# Set the provider check result to $null; Test-OZOLoggerProvider sets it on its first call, once per module import
$script:OZOLoggerProviderAvailable = $null

# CLASSES
# OZOLogger class
Class OZOLogger {
    # PROPERTIES: Booleans
    [Boolean] $writeOutput = $true
    # PROPERTIES: PSCustomObject Lists
    [System.Collections.Generic.List[PSCustomObject]] $Events = @()
    # PROPERTIES: Strings
    Hidden [String] $scriptName = $null
    # METHODS: Constructor method
    OZOLogger($ScriptName) {
        # Set properties
        $this.scriptName = $ScriptName
    }
    # METHODS: Write method
    [Void] Write([String]$Message,[String]$Level) {
        # Set the defaults; an unknown level is written as Information
        [Int32] $Id = 1000
        [String] $LevelName = "Information"
        # Switch on Level to set the event ID and the level name used in Events and for console output
        Switch($Level.ToLower()) {
            # Level is success; use event 1000 and break
            "success"     { $Id = 1000; $LevelName = "Success";     break }
            # Level is information; use event 1000 and break
            "information" { $Id = 1000; $LevelName = "Information"; break }
            # Level is warning; use event 1001 and break
            "warning"     { $Id = 1001; $LevelName = "Warning";     break }
            # Level is error; use event 1002 and break
            "error"       { $Id = 1002; $LevelName = "Error";       break }
        }
        # Set the event message, truncated to fit the event size limit; the Events list and the console keep the full message
        [String] $EventMessage = (ConvertTo-OZOLoggerEventMessage -Message $Message)
        # Control variable
        [Boolean] $Written = $false
        # Determine if the One Zero One provider is installed; it is checked once per module import
        If ((Test-OZOLoggerProvider) -eq $true) {
            # Provider is installed; try to write the event to it
            Try {
                New-WinEvent -ProviderName "One Zero One" -Id $Id -Payload $this.scriptName,$EventMessage -ErrorAction Stop
                # Success; record that the event was written
                $Written = $true
            } Catch {
                # Failure; report it in the verbose stream and fall back to the PowerShell provider
                Write-Verbose -Message ("OZOLogger could not write to the One Zero One provider: " + $_.Exception.Message)
            }
        }
        # Determine if the event has not been written yet
        If ($Written -eq $false) {
            # Event has not been written; try event 4100 on the Microsoft-Windows-PowerShell provider, with the 1.1.0 "Script output." marker that administrators' filters rely on
            Try {
                New-WinEvent -ProviderName "Microsoft-Windows-PowerShell" -Id 4100 -Payload $this.scriptName,"Script output.",$EventMessage -ErrorAction Stop
                # Success
            } Catch {
                # Failure; neither provider could be written, so report it in the verbose stream only, because a logger shouldn't stop its caller
                Write-Verbose -Message ("OZOLogger could not write to the event log: " + $_.Exception.Message)
            }
        }
        # Add this event to the Events list before any console output, so a console error that stops the caller can't lose it
        $this.Events.Add(([PSCustomObject]@{
            "Level"   = $LevelName
            "Message" = $Message
        }))
        # Determine if writeOutput is true and the session is user-interactive
        If ($this.writeOutput -eq $true -And (Test-OZOLoggerUserInteractive) -eq $true) {
            # Console output is on in an interactive session; switch on LevelName to write to the console stream for the level
            Switch($LevelName) {
                # LevelName is Success; write the message to the host in green
                "Success"     { Write-Host -ForegroundColor "Green" $Message }
                # LevelName is Information; write the message to the host
                "Information" { Write-Host $Message }
                # LevelName is Warning; write a warning
                "Warning"     { Write-Warning -Message $Message }
                # LevelName is Error; write an error, which follows only the global ErrorActionPreference because this is a class method
                "Error"       { Write-Error -Message $Message }
            }
        }
    }
    # METHODS: SetConsoleOutput method
    [Void] SetConsoleOutput([String]$Setting) {
        # Set the valid settings
        [Array] $Settings = @("on","off")
        # Determine if Setting is not a valid setting; an invalid Setting becomes "on"
        If ($Settings -NotContains $Setting.ToLower()) { $Setting = "on" }
        # Switch on Setting to set writeOutput
        Switch($Setting.ToLower()) {
            # Setting is on; turn console output on
            "on"  { $this.writeOutput = $true  }
            # Setting is off; turn console output off
            "off" { $this.writeOutput = $false }
        }
    }
}

# FUNCTIONS
# Test-OZOLoggerProvider function
Function Test-OZOLoggerProvider {
    # Private, not exported; return whether the One Zero One provider is installed, checking once per module import and giving the install hint once, in the verbose stream only
    # Parameters
    [CmdletBinding()]
    [OutputType([Boolean])]
    Param()
    # Determine if the provider has not been checked yet in this import
    If ($null -eq $script:OZOLoggerProviderAvailable) {
        # Provider has not been checked; try to find it
        Try {
            $script:OZOLoggerProviderAvailable = ($null -ne (Get-WinEvent -ListProvider "One Zero One" -ErrorAction SilentlyContinue))
            # Success
        } Catch {
            # Failure; Get-WinEvent failed or doesn't exist on this platform, so treat the provider as missing
            $script:OZOLoggerProviderAvailable = $false
        }
        # Determine if the provider is missing
        If ($script:OZOLoggerProviderAvailable -eq $false) {
            # Provider is missing; give the install hint once per import
            Write-Verbose -Message 'Please install the "One Zero One" Windows Event Log provider to support the optimal use of the OZOLogger module; until then, events are written to Microsoft-Windows-PowerShell/Operational as event 4100. See https://github.com/onezeroone-dev/OZO-Windows-Event-Log-Provider-Setup/blob/main/README.md for more information. A provider installed during this session is used after the module is imported again.'
        }
    }
    # Return
    return $script:OZOLoggerProviderAvailable
}

# ConvertTo-OZOLoggerEventMessage function
Function ConvertTo-OZOLoggerEventMessage {
    # Private, not exported; return the message, truncated to at most 30,000 characters ending in " [truncated]" if it is longer, without splitting a surrogate pair, because an event over the 64 KB ETW limit is lost
    # Parameters
    [CmdletBinding()]
    [OutputType([String])]
    Param(
        [Parameter(Mandatory=$true)][AllowEmptyString()][String] $Message
    )
    # Set the limit and the suffix
    [Int32] $Limit = 30000
    [String] $Suffix = " [truncated]"
    # Determine if the message is longer than the limit
    If ($Message.Length -gt $Limit) {
        # Message is longer than the limit; set the number of characters to keep so that, with the suffix, it is exactly the limit
        [Int32] $KeepLength = ($Limit - $Suffix.Length)
        # Determine if the last kept character is the first half of a surrogate pair, as most emoji are
        If ([Char]::IsHighSurrogate($Message, ($KeepLength - 1))) {
            # Last kept character is the first half of a surrogate pair; drop it so the pair isn't split, leaving the result one character under the limit
            $KeepLength--
        }
        # Return the message truncated, with the suffix
        return ($Message.Substring(0, $KeepLength) + $Suffix)
    }
    # Return the message unchanged; it is within the limit
    return $Message
}

# Test-OZOLoggerUserInteractive function
Function Test-OZOLoggerUserInteractive {
    # Private, not exported; a function rather than an inline check so that the unit tests can mock it
    # Parameters
    [CmdletBinding()]
    [OutputType([Boolean])]
    Param()
    # Return whether the session is user-interactive
    return [Environment]::UserInteractive
}

# New-OZOLogger function
Function New-OZOLogger {
    <#
        .SYNOPSIS
        Creates an OZOLogger object for writing events to the Windows Event Log.
        .DESCRIPTION
        The New-OZOLogger function returns an OZOLogger object. Its Write method writes a message to the Windows Event Log at the level you choose, adds it to the object's Events list and, in a user-interactive session, writes it to the console. Each event names the calling script as its source, or "Command-line input:" when the function is called from the command line.

        When the One Zero One provider is installed, events go to the One Zero One/Operational log as event 1000 (Success and Information), 1001 (Warning) or 1002 (Error). Otherwise they go to the Microsoft-Windows-PowerShell/Operational log as event 4100, always at level Information.
        .EXAMPLE
        $ozoLogger = New-OZOLogger
        $ozoLogger.Write("The backup finished.","Information")

        This example creates an OZOLogger object and writes an Information event. In a user-interactive session, the message is also written to the console.
        .EXAMPLE
        $ozoLogger = New-OZOLogger
        $ozoLogger.SetConsoleOutput("off")
        $ozoLogger.Write("The backup failed.","Error")
        $ozoLogger.Events

        This example turns console output off, writes an Error event, and then lists the events the object has written, with their levels and messages.
        .INPUTS
        None
        .OUTPUTS
        OZOLogger. This function returns an OZOLogger object.
        .LINK
        https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/blob/main/Documentation/New-OZOLogger.md
        .NOTES
        The Write method writes Error messages to the console with Write-Error. Because Write is a class method, that error follows only the global $ErrorActionPreference: -ErrorAction on the calling function and a local $ErrorActionPreference don't act on it, and a global $ErrorActionPreference of Stop makes it stop the caller. Redirection such as 2>$null hides it.

        The install hint (when the One Zero One provider is missing) and any failure to write an event are reported only in the verbose stream, and a caller's own -Verbose doesn't reach the Write method. To see them, set $global:VerbosePreference = "Continue", or use Write-OZOProvider -Verbose.
    #>

    # Parameters
    [System.Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object in memory only; it changes no system state.')]
    [CmdletBinding()]
    [OutputType('OZOLogger')]
    Param()
    # Determine if this function was called from the command line rather than from a script
    If ([String]::IsNullOrEmpty($MyInvocation.ScriptName)) {
        # Called from the command line; return an OZOLogger object with "Command-line input:" as the source
        return [OZOLogger]::new("Command-line input:")
    } Else {
        # Called from a script; return an OZOLogger object with the script name as the source
        return [OZOLogger]::new(((Split-Path -Path $MyInvocation.ScriptName -Leaf) + ":"))
    }
}

# Write-OZOProvider function
Function Write-OZOProvider {
    <#
        .SYNOPSIS
        Writes a message to the Windows Event Log.
        .DESCRIPTION
        The Write-OZOProvider function writes one message to the Windows Event Log at the level you choose. Each event names the calling script as its source, or "Command-line input:" when the function is called from the command line. It's a one-line alternative to New-OZOLogger for scripts that don't need an Events list. By default, it writes nothing to the console.

        When the One Zero One provider is installed, the event goes to the One Zero One/Operational log as event 1000 (Success and Information), 1001 (Warning) or 1002 (Error). Otherwise it goes to the Microsoft-Windows-PowerShell/Operational log as event 4100, always at level Information.
        .PARAMETER Message
        Specifies the message to write. A message over 30,000 characters is truncated in the event and ends in " [truncated]".
        .PARAMETER Level
        Specifies the level of the event: Success, Information, Warning or Error. Any other value is written as Information. The default is Information.
        .PARAMETER WriteToConsole
        Writes the message to the console as well as to the event log, when the session is user-interactive.
        .EXAMPLE
        Write-OZOProvider -Message "The backup finished." -Level "Success"

        This command writes a Success event, which is event 1000 when the One Zero One provider is installed.
        .EXAMPLE
        Write-OZOProvider "The disk is nearly full." "Warning"

        This command passes the message and the level by position: Message is first and Level is second.
        .EXAMPLE
        Write-OZOProvider -Message "The backup failed." -Level "Error" -WriteToConsole

        This command writes an Error event and, in a user-interactive session, also writes the message as a PowerShell error.
        .EXAMPLE
        Write-OZOProvider -Message "Testing the event log." -Verbose

        This command writes an Information event and shows the install hint, or any failure to write the event, in the verbose stream.
        .INPUTS
        None
        .OUTPUTS
        None. This function returns no output.
        .LINK
        https://github.com/onezeroone-dev/OZOLogger-PowerShell-Module/blob/main/Documentation/Write-OZOProvider.md
        .NOTES
        Message is the first positional parameter and Level is the second; these positions are part of the module's public interface and won't change.

        With WriteToConsole, Error messages are written with Write-Error; -ErrorAction on this function acts on that error, as does the global $ErrorActionPreference.

        The install hint (when the One Zero One provider is missing) and any failure to write an event are reported only in the verbose stream; use -Verbose to see them. A failure to write an event never stops the caller.
    #>

    # Parameters
    [CmdletBinding()]
    Param(
        [Parameter(Mandatory=$true,Position=0,HelpMessage="Specifies the message to write. A message over 30,000 characters is truncated in the event and ends in "" [truncated]"".")][String] $Message,
        [Parameter(Mandatory=$false,Position=1,HelpMessage="Specifies the level of the event: Success, Information, Warning or Error. Any other value is written as Information. The default is Information.")][String] $Level = "Information",
        [Parameter(Mandatory=$false,HelpMessage="Writes the message to the console as well as to the event log, when the session is user-interactive.")][Switch] $WriteToConsole
    )
    # Determine if this function was called from the command line rather than from a script; take the caller's name here, because New-OZOLogger would name this module file
    If ([String]::IsNullOrEmpty($MyInvocation.ScriptName)) {
        # Called from the command line; create an OZOLogger object with "Command-line input:" as the source
        [OZOLogger] $ozoLogger = [OZOLogger]::new("Command-line input:")
    } Else {
        # Called from a script; create an OZOLogger object with the calling script's name as the source
        [OZOLogger] $ozoLogger = [OZOLogger]::new(((Split-Path -Path $MyInvocation.ScriptName -Leaf) + ":"))
    }
    # Determine if WriteToConsole was not specified
    If ($WriteToConsole.IsPresent -eq $false) {
        # WriteToConsole was not specified; turn console output off
        $ozoLogger.SetConsoleOutput("off")
    }
    # Write the event, and the console output if it is on
    $ozoLogger.Write($Message,$Level)
}

# Export the public functions
Export-ModuleMember -Function `
    New-OZOLogger,
    Write-OZOProvider
