<#
    .SYNOPSIS
    Loads the OZOLogger module from this repository for the unit tests.
    .DESCRIPTION
    Imports OZOLogger\OZOLogger.psd1 from the repository, only once per session, because in Windows PowerShell 5.1 a re-imported module's class methods stay bound to the first import and mocks never reach them. If an OZOLogger module from another path (for example the copy installed from the PowerShell Gallery) is already loaded, the script throws, so the tests can never run against the wrong copy.

    It also sets $OZOTestMarker, the text that every test puts in its messages, and $OZOTestPsm1Path, the full path of the module file. Invoke-UnitTests.ps1 looks for the marker in the event logs after the run, as a second safety layer behind the New-WinEvent mocks.
    .EXAMPLE
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOLoggerUnderTest.ps1")
    Dot-source this script in a BeforeAll block to load the module under test.
#>
# Get the full paths of the module manifest and module file
$OZOTestPsd1Path = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\OZOLogger\OZOLogger.psd1")).ProviderPath
$OZOTestPsm1Path = (Resolve-Path -LiteralPath (Join-Path -Path $PSScriptRoot -ChildPath "..\..\OZOLogger\OZOLogger.psm1")).ProviderPath
# Set the marker that every test message carries; Invoke-UnitTests.ps1 searches the event logs for it. Set-Variable, because PSScriptAnalyzer can't see that the test files that dot-source this script use it
Set-Variable -Name OZOTestMarker -Value "OZOLoggerUnitTest"
# Define a function that clears the module's cached provider check, so each test starts as if the module had just been imported
Function Clear-OZOTestProviderCache {
    & (Get-Module -Name OZOLogger) { $script:OZOLoggerProviderAvailable = $null }
}
# Get any OZOLogger module that is already loaded
$OZOTestLoaded = @(Get-Module -Name OZOLogger)
# Determine if no OZOLogger module is loaded
If ($OZOTestLoaded.Count -eq 0) {
    # Not loaded; import the repository copy into the global scope, so Pester can mock commands with -ModuleName OZOLogger
    Import-Module -Name $OZOTestPsd1Path -Global -ErrorAction Stop
} ElseIf (@($OZOTestLoaded | Where-Object { $_.Path -ne $OZOTestPsm1Path }).Count -gt 0) {
    # Another copy is loaded; refuse to test it
    throw ("An OZOLogger module from another path is loaded (" + (($OZOTestLoaded | ForEach-Object { $_.Path }) -join ", ") + "). Run the tests in a new session with -NoProfile.")
}
