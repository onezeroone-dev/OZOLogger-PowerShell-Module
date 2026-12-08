<#
    .SYNOPSIS
    Runs the OZOLogger unit tests.
    .DESCRIPTION
    Imports Pester 5.5 or later explicitly, because Windows PowerShell 5.1 ships with Pester 3.4, then runs every test in the Tests\Unit folder. The unit tests mock New-WinEvent, so they need no elevation and never write to the event log. Run the script in both PowerShell 7 and Windows PowerShell 5.1.

    As a second safety layer behind the mocks, the script refuses to run in an elevated session, and after the run it searches the One Zero One and PowerShell Operational logs for events written since the run started that carry the tests' marker text. If it finds any, a mock failed to load: it reports them and exits with 1.

    The script exits with 0 only when the whole run passed. Otherwise it exits with the number of failed tests, containers and blocks (at least 1), so a test file that fails to load also fails the run. It writes a warning naming each skipped test, with the reason given to Set-ItResult -Skipped -Because, if any; skipped tests don't change the exit code.

    Tests named with a finding ID in square brackets (for example "[F1]") and tagged KnownIssue describe the intended behaviour for a finding in the code review that isn't fixed yet; they fail until it is.
    .PARAMETER Output
    Specifies the Pester output verbosity: None, Normal, Detailed or Diagnostic. The default is Normal.
    .EXAMPLE
    pwsh -NoProfile -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in PowerShell 7.
    .EXAMPLE
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tests\Invoke-UnitTests.ps1
    Runs the unit tests in Windows PowerShell 5.1.
#>

# Parameters
[CmdletBinding()]
Param (
    [Parameter(Mandatory = $false)][ValidateSet("None", "Normal", "Detailed", "Diagnostic")][String]$Output = "Normal"
)
# Determine if the session is elevated
If ((New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList ([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) -eq $true) {
    # Session is elevated; refuse to run, because the unit tests never need Administrator rights
    Write-Error -Message "Run the unit tests in a session that isn't elevated. They mock New-WinEvent and never need Administrator rights." -ErrorAction Continue
    exit 1
}
# Import Pester 5.5 or later; Windows PowerShell 5.1 ships with Pester 3.4
Import-Module -Name Pester -MinimumVersion 5.5.0 -ErrorAction Stop
# Note the start time, a second early, for the event log check after the run
$StartTime = (Get-Date).AddSeconds(-1)
# Configure Pester to run the unit tests
$Configuration = New-PesterConfiguration
$Configuration.Run.Path = (Join-Path -Path $PSScriptRoot -ChildPath "Unit")
$Configuration.Run.PassThru = $true
$Configuration.Output.Verbosity = $Output
# Run the tests
$Result = Invoke-Pester -Configuration $Configuration
# Iterate over the skipped tests; warn about each one, so a skip is never silent, without changing the exit code
ForEach ($Test in @($Result.Skipped | Where-Object { $null -ne $_ })) {
    # Get the reason that Set-ItResult -Skipped -Because recorded; a test skipped with -Skip, or without -Because, records none
    $Reason = (@($Test.ErrorRecord | Where-Object { $null -ne $_ } | ForEach-Object { $_.Exception.Message -replace '^is skipped(, because |$)', '' } | Where-Object { [String]::IsNullOrWhiteSpace($_) -eq $false }) -join "; ")
    # Determine if no reason was recorded
    If ([String]::IsNullOrEmpty($Reason) -eq $true) {
        # No reason; say so
        $Reason = "no reason given"
    }
    # Warn, naming the test and the reason
    Write-Warning -Message ("Skipped: " + $Test.ExpandedPath + " (" + $Reason + ")")
}
# Search the event logs for events the tests wrote, which would mean a New-WinEvent mock failed to load
$LeakedEvents = New-Object -TypeName System.Collections.Generic.List[Object]
ForEach ($Search in @(
    # Any event in the One Zero One log that carries the marker
    @{ Filter = @{ LogName = "One Zero One/Operational"; StartTime = $StartTime }; Pattern = "OZOLoggerUnitTest" }
    # A 4100 event that carries both the marker and OZOLogger's User Data marker 'Script output.'; Windows PowerShell 5.1 also logs its own 4100 events for errors the tests raise, and those don't carry it
    @{ Filter = @{ LogName = "Microsoft-Windows-PowerShell/Operational"; Id = 4100; StartTime = $StartTime }; Pattern = "(?s)(?=.*OZOLoggerUnitTest)(?=.*Name=.UserData.>Script output\.<)" }
)) {
    $Filter = $Search.Filter
    Try {
        # Get the events written since the run started that match the pattern
        ForEach ($WinEvent in @(Get-WinEvent -FilterHashtable $Filter -ErrorAction Stop | Where-Object { $_.ToXml() -match $Search.Pattern })) {
            # Found one; record it
            $LeakedEvents.Add($WinEvent)
        }
    } Catch {
        # Determine if the error is anything other than "no events found"
        If ($_.FullyQualifiedErrorId -notlike "NoMatchingEventsFound*") {
            # Couldn't read the log (for example it doesn't exist on this computer); warn, because this safety check then didn't run for that log, without changing the exit code
            Write-Warning -Message ("Could not search " + $Filter.LogName + " for events the tests may have written: " + $_.Exception.Message)
        }
    }
}
# Report the PowerShell and Pester versions in the verbose stream
Write-Verbose -Message ("PowerShell " + $PSVersionTable.PSVersion + ", Pester " + (Get-Module -Name Pester).Version)
# Determine if any test wrote a real event
If ($LeakedEvents.Count -gt 0) {
    # A mock failed; report the events and fail the run
    Write-Error -Message ("The unit tests wrote " + $LeakedEvents.Count + " real event(s) to the event log, so a New-WinEvent mock failed to load. Record IDs: " + (($LeakedEvents | ForEach-Object { $_.LogName + "#" + $_.RecordId }) -join ", ")) -ErrorAction Continue
    exit 1
}
# Determine if the run did not pass; a container that fails to load or a failed BeforeAll leaves its tests uncounted, so FailedCount alone can be 0
If ($Result.Result -ne "Passed") {
    # Run did not pass; exit with the number of failed tests, containers and blocks, and at least 1
    exit ([Math]::Max(1, ($Result.FailedCount + $Result.FailedContainersCount + $Result.FailedBlocksCount)))
}
# Run passed; exit with 0, so the caller sees success
exit 0
