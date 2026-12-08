BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOLoggerUnderTest.ps1")
    # Fail closed: every call to New-WinEvent in this file reaches a mock, never the real event log
    Mock -ModuleName OZOLogger New-WinEvent { }
    # The "One Zero One" provider is installed unless a test says otherwise
    Mock -ModuleName OZOLogger Get-WinEvent { [PSCustomObject]@{ Name = "One Zero One" } }
}

Describe "New-OZOLogger" {
    BeforeEach {
        # Start each test as if the module had just been imported, so the provider check runs again
        Clear-OZOTestProviderCache
    }
    It "returns one object of the OZOLogger class" {
        $Logger = @(New-OZOLogger)
        $Logger.Count | Should -Be 1
        $Logger[0].GetType().Name | Should -Be "OZOLogger"
    }
    It "returns a logger with console output on and an empty Events list" {
        $Logger = New-OZOLogger
        $Logger.writeOutput | Should -BeTrue
        @($Logger.Events).Count | Should -Be 0
    }
    It "names the calling test file as the source when called from a script" {
        $Logger = New-OZOLogger
        $Logger.scriptName | Should -BeExactly "New-OZOLogger.Tests.ps1:"
    }
    It "names the calling script as the source, and the events carry it" {
        $CallerPath = Join-Path -Path $TestDrive -ChildPath "OZOLoggerUnitTest-caller.ps1"
        Set-Content -LiteralPath $CallerPath -Value ('$Logger = New-OZOLogger; $Logger.SetConsoleOutput("off"); $Logger.Write("' + $OZOTestMarker + ' from a script","Information"); $Logger')
        $Logger = & $CallerPath
        $Logger.scriptName | Should -BeExactly "OZOLoggerUnitTest-caller.ps1:"
        Should -Invoke New-WinEvent -ModuleName OZOLogger -Times 1 -Exactly -ParameterFilter { $Payload[0] -eq "OZOLoggerUnitTest-caller.ps1:" }
    }
    It "names the source 'Command-line input:' when called from no script file" {
        $Logger = [ScriptBlock]::Create("New-OZOLogger").Invoke()[0]
        $Logger.scriptName | Should -BeExactly "Command-line input:"
    }
    It "takes no mandatory parameters" {
        @((Get-Command -Name New-OZOLogger).Parameters.Values | Where-Object { $_.Attributes | Where-Object { $_ -is [System.Management.Automation.ParameterAttribute] -and $_.Mandatory } }).Count | Should -Be 0
    }
}
