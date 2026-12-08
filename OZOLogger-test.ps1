# Manual demonstration, not a test: it imports the repository copy of OZOLogger and writes six REAL events to the event log (and to the console).
# Run it only on a lab computer. The automated unit tests are in Tests\; run Tests\Invoke-UnitTests.ps1 instead.
Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath "OZOLogger")

$ozoLoggerObject = New-OZOLogger
#$ozoLoggerObject.SetConsoleOutput("off")
$ozoLoggerObject.Write("This is an informational message written with an OZOLogger object.","Information")
$ozoLoggerObject.Write("This is a warning message written with an OZOLogger object.","Warning")
$ozoLoggerObject.Write("This is an error message written with an OZOLogger object.","Error")

Write-OZOProvider -Message "This is an informational message written with Write-OZOProvider." -Level "Information"
Write-OZOProvider -Message "This is a warning message written with Write-OZOProvider." -Level "Warning"
Write-OZOProvider -Message "This is an error message written with Write-OZOProvider." -Level "Error"
